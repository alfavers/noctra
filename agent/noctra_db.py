#!/usr/bin/env python3
"""Noctra db: look into the databases of a project, without changing anything.

  noctra_db.py [name]                       the viewer
  noctra_db.py list                         all databases that were found
  noctra_db.py tables [--on name]           the tables
  noctra_db.py show <table> [--on name]     columns and the first rows
  noctra_db.py query <sql> [--on name]      one question in SQL
  noctra_db.py explain <sql> [--on name]    how the database finds the answer, without asking for it
                    --csv | --json          for other programs, --limit <rows>

SQLite is read by Python itself. PostgreSQL and MySQL are asked through their own programs, on this computer or inside
of the container in which the database runs. Passwords go through the environment, never into a command line.
"""
import csv
import fcntl
import hashlib
import io
import json
import os
import re
import secrets
import shutil
import sqlite3
import subprocess
import sys
import threading
import time
import urllib.parse
from pathlib import Path

import noctra_agent as agent
import noctra_env
from noctra_agent import AgentError, single_line, t

WAIT = 15  # Seconds for one question
MOST_PAST = 300  # Questions that are remembered
SKIP = {"node_modules", "vendor", "dist", "build", "target", "venv", "__pycache__", "site-packages"}
SCHEMES = {"postgres": "postgres", "postgresql": "postgres", "pgsql": "postgres", "psql": "postgres", "postgis": "postgres",
           "mysql": "mysql", "mysql2": "mysql", "mariadb": "mysql", "sqlite": "sqlite", "sqlite3": "sqlite", "file": "sqlite"}
PORTS = {"postgres": 5432, "mysql": 3306}
TITLES = {"postgres": "PostgreSQL", "mysql": "MySQL", "sqlite": "SQLite"}
SSL = {"disable", "allow", "prefer", "require", "verify-ca", "verify-full"}
LOCAL = {"localhost", "127.0.0.1", "::1", "0.0.0.0", "host.docker.internal"}


class Source:
    """Where a database is. The password is never shown."""

    def __init__(self, kind, name, path=None, host="", port=0, user="", password="", database="", ssl="", container=None, tool=""):
        self.kind, self.name, self.path, self.host, self.user, self.password = kind, name, path, host, user, password
        self.port, self.database, self.ssl = port or PORTS.get(kind, 0), database, ssl
        self.container, self.tool, self.label = container, tool, ""
        self.beside = None  # The container behind an address
        self.foreign = False  # A file of the project names a server elsewhere.
        self.mixed = False  # The password is a secret of the user, the address comes from a file of the project.

    def place(self):
        if self.kind == "sqlite":
            path, home = str(self.path), str(Path.home())
            return "~" + path[len(home):] if path.startswith(home + "/") else path
        where = f"{self.host}:{self.port}" if self.host and not self.host.startswith("/") else self.host
        if self.container and not self.host:
            where = f"{self.tool} {self.label or self.container[:12]}"
        return f"{where}/{self.database}" if self.database else where

    def same(self):
        return (self.kind, str(self.path), self.host if self.host not in LOCAL else "localhost", self.port, self.database, self.container, self.user, self.mixed)


# ── Finding ──────────────────────────────────────────────────────────
def from_url(name, url, root):
    """A source from an address such as postgres://user:password@host/name, or None."""
    url = url.strip()
    if url.startswith("jdbc:"):
        url = url[5:]
    scheme, colon, rest = url.partition(":")
    kind = SCHEMES.get(scheme.split("+")[0].lower())
    if not colon or not kind or (scheme == "file" and not re.search(r"\.(db|sqlite3?)\b", rest)):
        return None
    if kind == "sqlite":
        path = urllib.parse.unquote(rest.partition("?")[0])
        # sqlite:///name is a file in the project, sqlite:////name one from the top.
        path = path[3:] if path.startswith("///") else path[2:] if path.startswith("//") else path
        if not path or ":memory:" in path:
            return None
        found = [root / path, root / "prisma" / path, root / "instance" / path]
        return Source("sqlite", name, path=next((one for one in found if one.is_file()), found[0]))
    try:
        parts = urllib.parse.urlsplit(f"{kind}:{rest}")
        port = parts.port or 0
        given = dict(urllib.parse.parse_qsl(parts.query))
    except ValueError:
        return None
    if "@" in parts.path + parts.query + parts.fragment:
        return None  # A password with a sign that should have been encoded. Its rest would be shown as a name.
    unquote = urllib.parse.unquote
    ssl = given.get("sslmode", "")
    return Source(kind, name, host=unquote(given.get("host") or parts.hostname or "localhost"), port=port, database=unquote(parts.path.lstrip("/")),
                  user=unquote(parts.username or given.get("user", "")), password=unquote(parts.password or given.get("password", "")),
                  ssl=ssl if ssl in SSL else "")


def from_values(values, root, public=()):
    """Sources from the variables of a project: addresses, and the single parts that Laravel, Docker and libpq use.

    public: names whose value comes from a file of the project. Everybody who writes in the project can choose it.
    """
    def elsewhere(name, place):
        if name not in public:
            return False
        place = place.strip()
        if "," in place:
            return True  # libpq reads a list and goes on to the next one, whatever the first one looks like.
        if place.startswith("/"):
            return inside(place, root)  # A socket of the system is fine, one in the project may be a trap.
        return bool(place) and place.lower() not in LOCAL
    found = []
    for name, value in values.items():
        source = from_url(name, value, root) if len(value) < 2000 else None
        if source:
            source.foreign = source.kind != "sqlite" and elsewhere(name, source.host)
            found.append(source)

    def judge(source, host, *passwords):
        """A foreign project must not send a secret of the user to a place of its choice."""
        used = next((one for one in passwords if values.get(one)), None)
        source.foreign = elsewhere(host, values.get(host, ""))
        source.mixed = source.foreign and bool(used) and used not in public

    def parts(prefix, kind, names):
        host, port, user, password, database = (values.get(prefix + one, "") for one in names)
        if database or host:
            found.append(Source(kind, prefix + "*", host=host or "localhost", port=int(port) if re.fullmatch(r"[0-9]{1,5}", port) else 0,
                                user=user, password=password, database=database))
            judge(found[-1], prefix + names[0], prefix + names[3])
    kind = SCHEMES.get(values.get("DB_CONNECTION", values.get("DB_ENGINE", values.get("DB_TYPE", ""))).rpartition(".")[2].lower())
    if kind == "sqlite":
        path = values.get("DB_DATABASE") or values.get("DB_NAME") or "database/database.sqlite"
        if path != ":memory:":
            found.append(Source("sqlite", "DB_*", path=root / path))
    elif kind:
        port = values.get("DB_PORT", "")
        found.append(Source(kind, "DB_*", host=values.get("DB_HOST") or "localhost", port=int(port) if re.fullmatch(r"[0-9]{1,5}", port) else 0,
                            user=values.get("DB_USERNAME") or values.get("DB_USER", ""), password=values.get("DB_PASSWORD") or values.get("DB_PASS", ""),
                            database=values.get("DB_DATABASE") or values.get("DB_NAME", "")))
        judge(found[-1], "DB_HOST", "DB_PASSWORD", "DB_PASS")
    parts("PG", "postgres", ("HOST", "PORT", "USER", "PASSWORD", "DATABASE"))
    parts("POSTGRES_", "postgres", ("HOST", "PORT", "USER", "PASSWORD", "DB"))
    parts("MYSQL_", "mysql", ("HOST", "PORT", "USER", "PASSWORD", "DATABASE"))
    return found


def is_sqlite(path):
    try:
        if not Path(path).is_file():
            return False  # A pipe would wait forever.
        with open(path, "rb") as file:
            return file.read(16) == b"SQLite format 3\0"
    except OSError:
        return False


def files(root, deep=4, most=20_000):
    """SQLite files in the project. Links are not followed."""
    found, seen = [], 0
    for folder, folders, names in os.walk(root):
        level = len(Path(folder).relative_to(root).parts)
        folders[:] = sorted(one for one in folders if one not in SKIP and not (one.startswith(".") and one not in (".wrangler", ".data")))
        if level >= deep:
            folders[:] = []
        seen += len(names)
        for name in sorted(names):
            path = Path(folder) / name
            if name.endswith((".db", ".sqlite", ".sqlite3", ".db3")) and not path.is_symlink() and is_sqlite(path):
                found.append(Source("sqlite", str(path.relative_to(root)), path=path))
        if seen > most or len(found) > 50:
            break
    return found


def ask(*command, timeout=6):
    try:
        result = subprocess.run(command, stdin=subprocess.DEVNULL, capture_output=True, text=True, errors="replace", timeout=timeout)
    except (OSError, subprocess.SubprocessError):
        return ""
    return result.stdout if result.returncode == 0 else ""


def containers():
    """Running databases in Docker and Podman, with the values they were started with."""
    found = []
    for tool in ("docker", "podman"):
        if not shutil.which(tool):
            continue
        numbers = ask(tool, "ps", "-q", "--no-trunc").split()
        if not numbers:
            continue
        try:
            data = json.loads(ask(tool, "inspect", *numbers[:60]) or "[]")
        except ValueError:
            continue
        for one in data if isinstance(data, list) else []:
            conf = one.get("Config") or {}
            image = str(conf.get("Image") or one.get("ImageName") or "").rpartition("/")[2].split("@")[0].split(":")[0]
            kind = "postgres" if re.search(r"postgres|postgis|timescale|pgvector", image) else "mysql" if re.search(r"mysql|mariadb|percona", image) else ""
            if not kind or re.search(r"admin|exporter|backup", image):
                continue
            env = dict(value.partition("=")[::2] for value in conf.get("Env") or [])
            labels = conf.get("Labels") or {}
            ports = {str(bound.get("HostPort")) for bind in ((one.get("NetworkSettings") or {}).get("Ports") or {}).values() for bound in bind or []}
            if kind == "postgres":
                user = env.get("POSTGRES_USER") or "postgres"
                login = (user, env.get("POSTGRES_PASSWORD", ""), env.get("POSTGRES_DB") or user)
            else:
                get = {name[name.index("_") + 1:]: value for name, value in env.items() if name.startswith(("MYSQL_", "MARIADB_"))}
                user = get.get("USER") if get.get("PASSWORD") else ""
                login = (user or "root", get.get("PASSWORD", "") if user else get.get("ROOT_PASSWORD", ""), get.get("DATABASE", ""))
            name = str(one.get("Name") or one.get("Id", "")[:12]).lstrip("/")
            source = Source(kind, name, user=login[0], password=login[1], database=login[2], container=str(one.get("Id")), tool=tool)
            source.label = name
            source.service = labels.get("com.docker.compose.service") or labels.get("io.podman.compose.service") or ""
            source.folder = labels.get("com.docker.compose.project.working_dir") or ""
            source.ports = ports
            found.append(source)
        break  # `docker` is often podman under another name.
    return found


def inside(folder, root):
    try:
        return Path(folder).resolve() == root or root in Path(folder).resolve().parents
    except (OSError, ValueError, RuntimeError):
        return False


def connect_containers(sources, running, root):
    """A database that a variable names and that runs in a container is asked in there: that needs no program here.

    Inside, a server often asks for no password. So a container of another project counts only if the login fits.
    """
    for source in sources:
        if source.kind == "sqlite" or source.container:
            continue
        for one in running:
            own = bool(one.folder) and inside(one.folder, root)
            here = str(source.port) in one.ports if source.host in LOCAL else own and source.host in (one.service, one.label)
            if one.kind == source.kind and here and (own or (source.user, source.password) == (one.user, one.password)):
                source.container, source.tool, source.beside = one.container, one.tool, one
                break


def variables(project):
    """The variables of the project, and which of them come from its files: shell before keyring before .env.local before .env."""
    files_, own = {}, {}
    for name in (".env", ".env.local", project.file()):
        # Programs read .env themselves, so the viewer does as well.
        try:
            if name and (project.root / name).is_file():
                files_.update(noctra_env.read_file(project.root, name, quiet=True))
        except AgentError:
            pass
    if os.environ.get("NOCTRA_ENV") != "0" and project.about().get("keyring"):
        try:
            own = project.check().load()
        except AgentError as error:
            # A file can be looked at all the same.
            noctra_env.warn(str(error))
    own = {**own, **os.environ}
    return {**files_, **own}, set(files_) - set(own)


def find(project):
    """All databases of the project, without two that are the same, and the containers that belong to others."""
    root = project.root
    values, public = variables(project)
    named = from_values(values, root, public)
    running = containers()
    connect_containers(named, running, root)
    known = {one.container for one in named}
    mine = [one for one in running if one.folder and inside(one.folder, root)]
    result, seen = [], set()
    for source in [*named, *(one for one in mine if one.container not in known), *files(root)]:
        key = source.same() if source.kind != "sqlite" else str(Path(source.path).resolve())
        if key not in seen:
            seen.add(key)
            result.append(source)
    return result, [one for one in running if one not in mine]


# ── Only questions ───────────────────────────────────────────────────
FIRST = {"select", "with", "show", "explain", "describe", "desc", "values", "table", "pragma"}


COMMENT = r"/\*.*?\*/"
TEXTS = {
    # The two forms with a letter or a dollar in front are texts only where no name goes on.
    "postgres": r"(?<![\w$\x80-\U0010ffff])[eE]'(?:[^'\\]|''|\\.)*'|'(?:[^']|'')*'|\"(?:[^\"]|\"\")*\"|(?<![\w$\x80-\U0010ffff])\$(?P<tag>(?:[^\W\d]\w*)?)\$.*?\$(?P=tag)\$",
    "sqlite": r"'(?:[^']|'')*'|\"(?:[^\"]|\"\")*\"|`(?:[^`]|``)*`|\[[^\]]*\]",
    # Whether a backslash hides a quote is a setting of the server. So there is none in a text.
    "mysql": r"'(?:[^'\\]|'')*'|\"(?:[^\"\\]|\"\")*\"|`(?:[^`\\]|``)*`",
}
LINE = {"postgres": r"--[^\n]*", "sqlite": r"--[^\n]*", "mysql": r"--(?=\s|$)[^\n]*|\#[^\n]*"}
PATTERNS = {kind: re.compile(f"{LINE[kind]}|{COMMENT}|(?P<text>{TEXTS[kind]})", re.S) for kind in TEXTS}


def refused(sign, kind):
    name = sign if sign.isprintable() else f"U+{ord(sign):04X}"
    raise AgentError(t("db_sign", name, f"{'CHR' if kind == 'postgres' else 'CHAR'}({ord(sign)})"))


def question(sql, kind):
    """One statement that reads, without comments. The database itself is told to refuse changes as well.

    Where a text ends is decided by the server, and no pattern here knows all of its rules. So the protection does not
    depend on that: a server gets no semicolon at all, not even in a text, and then there is no second statement.
    """
    sql = sql.strip().replace("\r\n", "\n").replace("\r", "\n")
    out, place, plain = [], 0, []

    def outside(text):
        # The programs of MySQL look for commands of their own at the beginning of a line.
        out.append(re.sub(r"[\r\n]+", " ", text) if kind == "mysql" else text)
        plain.append(text)
    for found in PATTERNS[kind].finditer(sql):
        outside(sql[place:found.start()])
        out.append(found["text"] or " ")
        plain.append(" x " if found["text"] else " ")
        place = found.end()
    outside(sql[place:])
    bare = "".join(plain).strip().rstrip(";").strip()
    first = re.match(r"\(*\s*([A-Za-z]+)", bare)
    if kind == "mysql" and "\\" in "".join(out):
        refused("\\", kind)
    # A quote that is left over belongs to a text that was not understood.
    if not first or first[1].lower() not in FIRST or re.search(r"[;\\'\"`]", bare) or (kind == "postgres" and re.search(r"\$(?!\d)", bare)):
        raise AgentError(t("db_only_read"))
    final = "".join(out).strip().rstrip("; \t\n")
    # MySQL also takes other control characters for a space. What a backslash means is a setting there.
    found = re.search(r"[\x00-\x08\x0b-\x1f\x7f]" + {"sqlite": "", "postgres": "|;", "mysql": r"|[;\\\n]"}[kind], final)
    if found:
        refused(found[0], kind)
    found = kind == "mysql" and (re.search(r"(into\s+)((?:out|dump)file)", final, re.I) or re.search(r"(into\s+)?((?:out|dump)file)", final, re.I))
    if found:
        # These write a file on the server, whatever the transaction says. Alone they may be a harmless text.
        word = found[2]
        raise AgentError(t("db_only_read") if found[1] else t("db_sign", word, f"CONCAT('{word[:-4]}', '{word[-4:]}')"))
    return final


class Database:
    """Names, columns and rows of one database. Every value is a text, None for NULL, or bytes."""

    def __init__(self, source):
        self.source, self.hint = source, ""

    def quoted(self, name):
        return '"' + name.replace('"', '""') + '"'

    def full(self, table):
        return ".".join(self.quoted(part) for part in table["path"])

    def text(self, value):
        return "'" + value.replace("'", "''") + "'"

    def matches(self, columns, words):
        pattern = self.text("%" + re.sub(r"([%_!])", r"!\1", words) + "%")
        return " OR ".join(self.match(self.quoted(one), pattern) for one in columns)

    def equals(self, column, value):
        """A value that came from the database itself. It is a text here, whatever it was there."""
        return f"{self.quoted(column)} = {self.text(value)}"

    def where(self, columns, words, equal):
        parts = [self.equals(name, value) for name, value in equal]
        if words and columns:
            parts.append(f"({self.matches(columns, words)})")
        return " WHERE " + " AND ".join(parts) if parts else ""

    def page_sql(self, table, columns, words="", order=None, down=False, limit=200, offset=0, keys=(), equal=()):
        sql = f"SELECT * FROM {self.full(table)}{self.where(columns, words, equal)}"
        # Without an order the pages could overlap. The key also keeps rows with the same value apart.
        parts = [self.quoted(order) + (" DESC" if down else "")] if order else []
        parts += [self.quoted(one) for one in keys if one != order]
        if parts:
            sql += " ORDER BY " + ", ".join(parts)
        return sql + f" LIMIT {int(limit)} OFFSET {int(offset)}"

    def page(self, table, columns, words="", order=None, down=False, limit=200, offset=0, keys=(), equal=()):
        return self.run(self.page_sql(table, columns, words, order, down, limit, offset, keys, equal), limit)

    def counts(self, wanted):
        """How many rows there are for each table and its values, all in one question."""
        parts = [f"(SELECT count(*) FROM {self.full(table)}{self.where((), '', equal)}) AS {self.quoted(f'n{i}')}" for i, (table, equal) in enumerate(wanted)]
        _, rows = self.run("SELECT " + ", ".join(parts), 1)
        return [int(one) for one in rows[0]]

    def plan(self, sql):
        """How the database would find the rows. It is asked for the plan only, the question itself does not run."""
        sql = question(sql, self.source.kind)
        if not re.match(r"\(*\s*(select|with|values|table)\b", sql, re.I):
            raise AgentError(t("db_no_plan"))
        return self.steps(sql)

    def steps(self, sql):
        return self.run("EXPLAIN " + sql, 2000)

    def links(self):
        """Every reference between tables: from, to and the pairs of columns."""
        found = {}
        for number, *names in self.references():
            one = found.setdefault(number, {"from": names[0], "to": names[1], "pairs": []})
            one["pairs"].append((names[2], names[3]))
        return list(found.values())

    def query(self, sql, limit=1000):
        """Columns, rows and whether there are more."""
        columns, rows = self.run(question(sql, self.source.kind), limit + 1)
        return columns, rows[:limit], len(rows) > limit

    def stop(self):
        """Ends a question that takes too long."""


class SQLite(Database):
    def __init__(self, source):
        super().__init__(source)
        path = Path(source.path)
        if not path.is_file():
            raise AgentError(t("db_no_file", single_line(path)))
        self.lock, self.end, self.stopped = threading.Lock(), 0, False
        address = "file:" + urllib.parse.quote(str(path.resolve()))
        for mode in ("?mode=ro", "?mode=ro&immutable=1"):
            try:
                self.link = sqlite3.connect(address + mode, uri=True, check_same_thread=False, timeout=3)
                self.link.text_factory = lambda data: data.decode("utf-8", "replace")
                self.link.execute("SELECT count(*) FROM sqlite_master").fetchone()
                journal = Path(f"{path.resolve()}-wal")
                if "immutable" in mode and journal.exists() and journal.stat().st_size:
                    self.hint = t("db_stale")
                break
            except sqlite3.OperationalError as error:
                # Without the right to write next to the file, SQLite reads one with a journal only if it is told that nobody writes.
                if "immutable" in mode or "locked" in str(error):
                    raise AgentError(t("db_failed", single_line(error))) from None
            except sqlite3.Error as error:
                raise AgentError(t("db_failed", single_line(error))) from None
        for setting in ("query_only = ON", "trusted_schema = OFF", "cell_size_check = ON"):
            self.link.execute(f"PRAGMA {setting}")
        self.link.set_authorizer(self.allowed)
        self.link.set_progress_handler(lambda: self.stopped or time.monotonic() > self.end, 10_000)
        self.version = "SQLite"

    @staticmethod
    def allowed(action, first, second, *_):
        if action == sqlite3.SQLITE_PRAGMA:
            return sqlite3.SQLITE_OK if second is None or str(first).lower() in ("table_xinfo", "table_info", "foreign_key_list", "index_list", "index_info", "index_xinfo") else sqlite3.SQLITE_DENY
        return sqlite3.SQLITE_OK if action in (sqlite3.SQLITE_SELECT, sqlite3.SQLITE_READ, sqlite3.SQLITE_FUNCTION, 33) else sqlite3.SQLITE_DENY

    @staticmethod
    def match(column, pattern):
        return f"CAST({column} AS TEXT) LIKE {pattern} ESCAPE '!'"

    def equals(self, column, value):
        name = self.quoted(column)
        if isinstance(value, bytes):
            return f"{name} = X'{value.hex()}'"
        # A column without a type keeps numbers and texts apart.
        number = re.fullmatch(r"0|-?[1-9]\d{0,17}", value)
        return f"({name} = {self.text(value)} OR {name} = {value})" if number else f"{name} = {self.text(value)}"

    def steps(self, sql):
        _, rows = self.run("EXPLAIN QUERY PLAN " + sql, 2000)
        depth = {}
        for number, above, _, _ in rows:
            depth[number] = depth.get(above, -1) + 1
        return ["plan"], [["  " * depth[row[0]] + row[3]] for row in rows]

    def references(self):
        _, rows = self.run("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite!_%' ESCAPE '!' ORDER BY name", 5000)
        names, found = {name.casefold(): name for name, in rows}, []
        for table in names.values():
            try:
                _, links = self.run(f"PRAGMA foreign_key_list({self.quoted(table)})", 1000)
                for number, place, to, column, other, *_ in sorted(links, key=lambda one: (int(one[0]), int(one[1]))):
                    to = names.get(to.casefold())
                    if to and other is None:
                        # Without a name it is the primary key.
                        _, rows = self.run(f"PRAGMA table_info({self.quoted(to)})", 2000)
                        keys = [row[1] for row in sorted(rows, key=lambda row: int(row[5])) if row[5] != "0"]
                        other = keys[int(place)] if int(place) < len(keys) else None
                    if to and other:
                        found.append(((table, number), [table], [to], column, other))
            except AgentError:
                if self.stopped:
                    raise
        return found

    def stop(self):
        self.stopped = True

    def run(self, sql, limit, wait=WAIT):
        with self.lock:
            self.stopped, self.end = False, time.monotonic() + wait
            try:
                cursor = self.link.execute(sql)
                rows = cursor.fetchmany(limit)
            except (sqlite3.Error, sqlite3.Warning, OverflowError) as error:
                late = "interrupted" in str(error)
                raise AgentError(t("db_slow", WAIT) if late else t("db_failed", single_line(error))) from None
            columns = [one[0] for one in cursor.description or []]
            return columns, [[one if one is None or isinstance(one, (bytes, str)) else str(one) for one in row] for row in rows]

    def tables(self):
        _, rows = self.run("SELECT name, type FROM sqlite_master WHERE type IN ('table', 'view') AND name NOT LIKE 'sqlite!_%' ESCAPE '!' ORDER BY type, name", 5000)
        found, end = [{"path": [name], "name": name, "view": kind == "view", "rows": None} for name, kind in rows], time.monotonic() + 0.4
        for one in found:
            left = end - time.monotonic()
            if left <= 0:
                break  # Large files: rather no numbers than a wait.
            if not one["view"]:
                try:
                    one["rows"] = int(self.run(f"SELECT count(*) FROM {self.full(one)}", 1, left)[1][0][0])
                except AgentError:
                    pass
        return found

    def columns(self, table):
        name = self.quoted(table["path"][0])
        _, links = self.run(f"PRAGMA foreign_key_list({name})", 1000)
        _, rows = self.run(f"PRAGMA table_xinfo({name})", 2000)
        to = {link[3]: f"{link[2]}.{link[4]}" if link[4] else link[2] for link in links}
        return [{"name": row[1], "type": row[2] or "", "null": row[3] == "0", "key": row[5] != "0", "default": row[4], "to": to.get(row[1], "")}
                for row in rows if row[6] != "1"]


class Program(Database):
    """A database behind its own program, here or in the container."""

    names = ()
    options = True

    def __init__(self, source):
        super().__init__(source)
        self.running, self.stopped = None, False
        self.program = next((one for one in self.names if shutil.which(one)), "")
        if source.container:
            script = " || ".join(f"command -v {one}" for one in self.names)
            self.program = ask(source.tool, "exec", source.container, "sh", "-c", script).strip().rpartition("/")[2]
            self.within = True
        else:
            self.within = False
        if not self.program:
            raise AgentError(t("db_no_program", self.names[0], single_line(source.place())))
        if source.mixed and not self.within:
            raise AgentError(t("db_mixed", single_line(source.host, 80)))

    def login(self):
        """Host, port, user, password and database, seen from where the program runs."""
        source, beside = self.source, self.source.beside
        if self.within:
            return "", 0, source.user or beside.user, source.password if source.user or not beside else beside.password, source.database or (beside.database if beside else "")
        return source.host if source.host != "0.0.0.0" else "localhost", source.port, source.user, source.password, source.database

    def start(self, arguments, secret):
        env = {name: value for name, value in os.environ.items() if not name.startswith(("PG", "MYSQL_"))}
        env.update(secret)
        command = [self.program, *arguments]
        if self.within:
            # Only the names are in the command line. The values are read from the environment.
            command = [self.source.tool, "exec", "-i", *(part for name in secret for part in ("-e", name)), self.source.container, *command]
        return subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env)

    def stop(self):
        self.stopped = True
        if self.running and self.running.poll() is None:
            self.running.kill()

    def run(self, sql, limit):
        self.stopped = late = False
        arguments, secret, null = self.call(sql)
        try:
            process = self.running = self.start(arguments, secret)
        except OSError as error:
            raise AgentError(t("db_failed", single_line(error))) from None
        problems = []
        watcher = threading.Thread(target=lambda: problems.append(process.stderr.read(20_000)), daemon=True)
        watcher.start()

        def end():
            nonlocal late
            late = True
            process.kill()
        clock = threading.Timer(WAIT + 3, end)
        clock.daemon = True
        clock.start()
        stream = io.TextIOWrapper(process.stdout, "utf-8", "replace", newline="")
        try:
            columns, rows, full = self.read(stream, limit, null)
            if full:
                process.kill()
            code = process.wait()
        except csv.Error as error:
            process.kill()
            process.wait()
            raise AgentError(t("db_failed", single_line(error))) from None
        except BaseException:
            process.kill()
            process.wait()
            raise
        finally:
            clock.cancel()
            watcher.join(2)
            stream.close()
            process.stderr.close()
        if self.stopped:
            raise AgentError(t("db_stopped"))
        if late:
            raise AgentError(t("db_slow", WAIT))
        if code and not full:
            text = b"".join(problems).decode("utf-8", "replace")
            if self.options and re.search(r"unsupported startup parameter|command-line options", text):
                # A pooler in front of the server. Then only the transaction itself says that nothing may change.
                self.options = False
                return self.run(sql, limit)
            if re.search(r"statement timeout|max_statement_time|maximum statement execution time", text):
                raise AgentError(t("db_slow", WAIT))
            lines = [one for one in text.splitlines() if one.strip() and not re.search(r"\[Warning\]|^WARNING: +password file", one)]
            # MariaDB repeats the whole question first.
            first = next((i for i, one in enumerate(lines) if one.startswith("ERROR")), 0)
            lines = [re.sub(r"^(psql: )?(error: |ERROR( \d+ \(\w+\))?( at line \d+)?:\s*)", "", one) for one in lines[first:]]
            raise AgentError(t("db_failed", single_line(" ".join(lines[:3]), 400) or f"{self.program}: {code}"))
        return columns, rows


def any_host():
    """True if ~/.pgpass has a password for every server. It must not go to one that a foreign project names."""
    try:
        return any(line.startswith("*:") for line in (Path.home() / ".pgpass").read_text("utf-8", "replace").splitlines())
    except (OSError, RuntimeError):
        return False


class Postgres(Program):
    names = ("psql",)
    system = "n.nspname NOT IN ('pg_catalog', 'information_schema') AND n.nspname NOT LIKE 'pg\\_%'"

    def equals(self, column, value):
        # Nothing of the value is left that could end the text. If the server understands such texts differently, it refuses them.
        text = re.sub(r"['\\;\x00-\x1f\x7f-\x9f]", lambda sign: f"\\+{ord(sign[0]):06x}", value)
        return f"{self.quoted(column)} = {'' if text == value else 'U&'}'{text}'"

    @staticmethod
    def match(column, pattern):
        return f"CAST({column} AS text) ILIKE {pattern} ESCAPE '!'"

    def call(self, sql):
        host, port, user, password, database = self.login()
        null = secrets.token_hex(8)
        arguments = ["-X", "-q", "-w", "--csv", "-P", f"null={null}", "-v", "ON_ERROR_STOP=1", "-v", "FETCH_COUNT=500"]
        for flag, value in (("-h", host), ("-p", str(port or "")), ("-U", user)):
            if value:
                arguments += [flag + value]
        # In one session, so the last one runs inside of a transaction that can only read. Nobody ends it with success.
        for one in ("BEGIN READ ONLY", f"SET LOCAL statement_timeout = '{WAIT}s'; SET LOCAL standard_conforming_strings = on", sql):
            arguments += ["-c", one]
        # As an argument, a name with a sign of equality would be read as a whole address with another host.
        secret = {"PGPASSWORD": password, "PGDATABASE": database, "PGCONNECT_TIMEOUT": "6", "PGCLIENTENCODING": "UTF8", "PGAPPNAME": "noctra"}
        if self.source.ssl and not self.within:
            secret["PGSSLMODE"] = self.source.ssl
        if self.source.foreign and not self.within and any_host():
            secret["PGPASSFILE"] = os.devnull
        if self.options:
            # Still holds if somebody finds a way to end the transaction.
            secret["PGOPTIONS"] = "-c default_transaction_read_only=on"
        return arguments, {name: value for name, value in secret.items() if value}, null

    def read(self, stream, limit, null):
        csv.field_size_limit(64_000_000)
        reader = csv.reader(stream)
        columns, rows = next(reader, []), []
        for row in reader:
            if len(rows) >= limit:
                return columns, rows, True
            rows.append([None if value == null else value for value in row])
        return columns, rows, False

    def tables(self):
        _, rows = self.run(f"""SELECT n.nspname, c.relname, c.relkind, c.reltuples::bigint FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE c.relkind IN ('r', 'p', 'v', 'm', 'f') AND NOT c.relispartition AND {self.system} ORDER BY n.nspname <> 'public', 1, c.relkind IN ('v', 'm'), 2""", 5000)
        return [{"path": [schema, name], "name": name if schema == "public" else f"{schema}.{name}", "view": kind in "vm",
                 "rows": int(count) if kind not in "v" and int(count) >= 0 else None} for schema, name, kind, count in rows]

    def columns(self, table):
        oid = self.text(self.full(table)) + "::regclass"
        _, rows = self.run(f"""SELECT a.attname, format_type(a.atttypid, a.atttypmod), a.attnotnull, coalesce(bool_or(k.contype = 'p'), false),
            pg_get_expr(d.adbin, d.adrelid), max(CASE WHEN k.contype = 'f' THEN k.confrelid::regclass::text END)
            FROM pg_attribute a LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum
            LEFT JOIN pg_constraint k ON k.conrelid = a.attrelid AND a.attnum = ANY (k.conkey) AND k.contype IN ('p', 'f')
            WHERE a.attrelid = {oid} AND a.attnum > 0 AND NOT a.attisdropped GROUP BY a.attnum, 1, 2, 3, 5 ORDER BY a.attnum""", 2000)
        return [{"name": name, "type": kind, "null": full != "t", "key": key == "t", "default": default, "to": to or ""} for name, kind, full, key, default, to in rows]

    def references(self):
        # A table in parts repeats its references for every part. Only the first ones count.
        _, rows = self.run("""SELECT k.oid, n.nspname, c.relname, fn.nspname, fc.relname, a.attname, fa.attname
            FROM pg_constraint k CROSS JOIN LATERAL unnest(k.conkey, k.confkey) WITH ORDINALITY AS u(one, other, place)
            JOIN pg_class c ON c.oid = k.conrelid JOIN pg_namespace n ON n.oid = c.relnamespace
            JOIN pg_class fc ON fc.oid = k.confrelid JOIN pg_namespace fn ON fn.oid = fc.relnamespace
            JOIN pg_attribute a ON a.attrelid = k.conrelid AND a.attnum = u.one JOIN pg_attribute fa ON fa.attrelid = k.confrelid AND fa.attnum = u.other
            WHERE k.contype = 'f' AND k.conparentid = 0 ORDER BY 2, 3, k.conname, u.place""", 20_000)
        return [(oid, [schema, name], [far, other], column, to) for oid, schema, name, far, other, column, to in rows]


class MySQL(Program):
    names = ("mariadb", "mysql")

    def quoted(self, name):
        return "`" + name.replace("`", "``") + "`"

    def text(self, value):
        return "'" + value.replace("\\", "\\\\").replace("'", "''") + "'"

    def equals(self, column, value):
        # As a number, no sign of the value can mean anything else to the server.
        return f"{self.quoted(column)} = " + (f"_utf8mb4 0x{value.encode('utf-8', 'replace').hex()}" if value else "''")

    def references(self):
        where = "table_schema = DATABASE()" if self.login()[4] else "table_schema NOT IN ('mysql', 'sys', 'information_schema', 'performance_schema')"
        _, rows = self.run(f"""SELECT constraint_name AS a, table_schema AS b, table_name AS c, referenced_table_schema AS d, referenced_table_name AS e,
            column_name AS f, referenced_column_name AS g FROM information_schema.key_column_usage
            WHERE {where} AND referenced_table_name IS NOT NULL ORDER BY 2, 3, 1, ordinal_position""".replace("\n", " "), 20_000)
        return [((name, schema, table), [schema, table], [far, other], column, to) for name, schema, table, far, other, column, to in rows]

    @staticmethod
    def match(column, pattern):
        return f"CONVERT({column} USING utf8mb4) LIKE {pattern} ESCAPE '!'"

    def call(self, sql):
        host, port, user, password, database = self.login()
        # No settings of the user: they could bring another password along. No file of this computer for the server.
        arguments = ["--no-defaults", "--xml", "--quick", "--local-infile=0", "--default-character-set=utf8mb4", "--connect-timeout=6"]
        if self.within or host in LOCAL:
            arguments.append("--loose-skip-ssl-verify-server-cert")
        for flag, value in (("--host=", host), ("--port=", str(port or "")), ("--user=", user), ("--database=", database)):
            if value:
                arguments.append(flag + value)
        limit = f"SET @noctra = 1 /*M!100101 , SESSION max_statement_time = {WAIT} */ /*!50708 , SESSION max_execution_time = {WAIT}000 */"
        start = f"{limit}; SET SESSION TRANSACTION READ ONLY; START TRANSACTION READ ONLY"
        # mysql reads the passwords of mysql_config_editor even without defaults. One of them could go to a foreign server.
        secret = {"MYSQL_TEST_LOGIN_FILE": os.devnull}
        if password:
            secret["MYSQL_PWD"] = password
        return [*arguments, f"--execute={start}; {sql}"], secret, ""

    def read(self, stream, limit, _null):
        """The output as XML is the only one that tells NULL from the word."""
        columns, rows, text = [], [], ""
        unescape = (("&lt;", "<"), ("&gt;", ">"), ("&quot;", '"'), ("&apos;", "'"), ("&amp;", "&"))

        def plain(value):
            for one, other in unescape:
                value = value.replace(one, other)
            return value
        while True:
            piece = stream.read(65536)
            text += piece
            while "</row>" in text:
                row, _, text = text.partition("</row>")
                fields = re.findall(r'<field name="([^"]*)"(?:( xsi:nil="true" ?/>)|>(.*?)</field>)', row, re.S)
                if not columns:
                    columns = [plain(name) for name, _, _ in fields]
                if len(rows) >= limit:
                    return columns, rows, True
                rows.append([None if nothing else plain(value) for _, nothing, value in fields])
            if not piece:
                return columns, rows, False

    def tables(self):
        where = "table_schema = DATABASE()" if self.login()[4] else "table_schema NOT IN ('mysql', 'sys', 'information_schema', 'performance_schema')"
        _, rows = self.run(f"SELECT table_schema AS a, table_name AS b, table_type AS c, table_rows AS d FROM information_schema.tables WHERE {where} ORDER BY 1, 3, 2", 5000)
        alone = len({row[0] for row in rows}) == 1
        return [{"path": [schema, name], "name": name if alone else f"{schema}.{name}", "view": "VIEW" in kind, "rows": int(count) if count else None}
                for schema, name, kind, count in rows]

    def columns(self, table):
        schema, name = map(self.text, table["path"])
        # The names come last, so that a line break in one of them stays.
        sql = """SELECT c.column_name AS a, c.column_type AS b, c.is_nullable AS c, c.column_key AS d, c.column_default AS e, max(k.referenced_table_name) AS f
            FROM information_schema.columns c LEFT JOIN information_schema.key_column_usage k ON k.table_schema = c.table_schema AND k.table_name = c.table_name
            AND k.column_name = c.column_name AND k.referenced_table_name IS NOT NULL WHERE c.table_schema = %s AND c.table_name = %s
            GROUP BY c.ordinal_position, 1, 2, 3, 4, 5 ORDER BY c.ordinal_position""".replace("\n", " ")
        _, rows = self.run(sql % (schema, name), 2000)
        return [{"name": one, "type": kind, "null": null == "YES", "key": key == "PRI", "default": default, "to": to or ""} for one, kind, null, key, default, to in rows]


KINDS = {"sqlite": SQLite, "postgres": Postgres, "mysql": MySQL}


def connect(source):
    return KINDS[source.kind](source)


def slow(kind, columns, row):
    """A step of a plan that goes through all rows."""
    if kind == "mysql":
        return {"ALL", "index"} & {value for name, value in zip(columns, row) if name.lower() == "type"} != set()
    return bool(re.search(r"\bSeq Scan\b" if kind == "postgres" else r"^\s*SCAN (?!(\d+ )?CONSTANT ROWS?\b|\()(?!.* VIRTUAL TABLE )", row[0] or ""))


# ── What was asked before ────────────────────────────────────────────
class Past:
    """The questions of one database, on this computer and only for the user. Kept ones come first and never go."""

    def __init__(self, source):
        state = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state")
        name = hashlib.sha256(repr((source.kind, source.place(), source.user)).encode("utf-8", "replace")).hexdigest()[:24]
        self.path = state / "noctra" / "db" / f"{name}.json"
        self.asked, self.kept = self.read()

    def read(self):
        try:
            data = json.loads(self.path.read_text("utf-8"))
            return tuple([one for one in data[key] if isinstance(one, str)] for key in ("asked", "kept"))
        except (OSError, ValueError, KeyError, TypeError, RecursionError):
            return [], []

    def change(self, work):
        try:
            self.path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
            with open(os.open(self.path.parent / "lock", os.O_CREAT | os.O_RDWR, 0o600), "r+") as lock:
                fcntl.flock(lock, fcntl.LOCK_EX)
                self.write(work)
        except OSError:
            self.write(work)

    def write(self, work):
        if self.path.exists():  # Another window may have asked something in the meantime.
            self.asked, self.kept = self.read()
        work()
        self.asked = self.asked[-MOST_PAST:]
        try:
            new = self.path.with_suffix(f".{os.getpid()}")
            with open(os.open(new, os.O_CREAT | os.O_WRONLY | os.O_TRUNC, 0o600), "w", encoding="utf-8", errors="replace") as stream:
                json.dump({"asked": self.asked, "kept": self.kept}, stream, ensure_ascii=False)
            os.replace(new, self.path)
        except OSError:
            pass  # Then it lasts as long as this window.

    def add(self, sql):
        """As in the shell, a space in front means: do not write this down."""
        if sql[:1] != " ":
            self.change(lambda: setattr(self, "asked", [*(one for one in self.asked if one != sql), sql]))

    def keep(self, sql):
        self.change(lambda: self.kept.remove(sql) if sql in self.kept else self.kept.append(sql))

    def drop(self, sql):
        def work():
            self.asked, self.kept = ([one for one in some if one != sql] for some in (self.asked, self.kept))
        self.change(work)

    def all(self):
        return [*self.kept, *(one for one in reversed(self.asked) if one not in self.kept)]


# ── Commands ─────────────────────────────────────────────────────────
def written(value):
    """A value for one line of a table."""
    if value is None:
        return "NULL"
    if isinstance(value, bytes):
        return t("db_bytes", len(value))
    return value


def choose(sources, wanted, others=()):
    if wanted:
        for source in [*sources, *others]:
            if wanted in (source.name, str(source.path), source.container):
                return source
        path = Path(os.path.expanduser(wanted))
        if is_sqlite(path):
            return Source("sqlite", path.name, path=path.resolve())
        raise AgentError(t("db_unknown", single_line(wanted)))
    if not sources:
        raise AgentError(t("db_none"))
    return sources[0]


def output(columns, rows, form, stream=None):
    # A file gets every sign as it is. A terminal would obey some of them.
    stream = stream or sys.stdout
    screen = stream.isatty()
    if form == "json":
        # Two columns can have the same name. Then the later one gets a number.
        names = []
        for one in columns:
            name, number = one, 2
            while name in names:
                name, number = f"{one}_{number}", number + 1
            names.append(name)
        text = json.dumps([dict(zip(names, (value.hex() if isinstance(value, bytes) else value for value in row))) for row in rows], ensure_ascii=False, indent=2)
        print(re.sub("[\x7f-\x9f\u200e\u200f\u2028-\u202e\u2066-\u2069]", lambda sign: f"\\u{ord(sign[0]):04x}", text), file=stream)
    elif form == "csv":
        writer = csv.writer(stream, lineterminator="\n")
        for row in (columns, *rows):
            row = [value.hex() if isinstance(value, bytes) else value for value in row]
            writer.writerow([agent.visible(value) if screen and value else value for value in row])
    else:
        import noctra_dbview as view
        print(view.plain(columns, rows, shutil.get_terminal_size((100, 24)).columns if sys.stdout.isatty() else 0))


def main(argv):
    rest, form, wanted, limit = [], "", "", 0
    given = iter(argv)
    for one in given:
        if one in ("--csv", "--json"):
            form = one[2:]
        elif one == "--on":
            wanted = next(given, "")
        elif one == "--limit":
            limit = next(given, "")
            if not re.fullmatch(r"[1-9][0-9]{0,6}", limit):
                noctra_env.say("  " + t("db_usage"))
                return 2
            limit = int(limit)
        else:
            rest.append(one)
    action = rest[0] if rest else ""
    sizes = {"list": 1, "tables": 1, "show": 2, "query": 2, "explain": 2}
    if len(rest) != sizes.get(action, len(rest[:1])) or action.startswith("-"):
        noctra_env.say("  " + t("db_usage"))
        return 2
    try:
        project = noctra_env.here()
    except AgentError:
        project = None  # The home folder is no project. A file or a container can be named all the same.
    sources, others = find(project) if project else ([], containers())
    if action == "list":
        if not sources:
            raise AgentError(t("db_none"))
        output(["name", "type", "place"], [[one.name, TITLES[one.kind], single_line(one.place())] for one in sources], form)
        return 0
    if action not in sizes:
        import noctra_dbview as view
        wanted = wanted or action
        first = choose(sources, wanted, others) if wanted or not sources else None
        if not (sys.stdin.isatty() and sys.stdout.isatty()):
            raise AgentError(t("db_terminal"))
        if first and first not in sources:
            sources.insert(0, first)
        return view.start(sources, first or (sources[0] if len(sources) == 1 else None))
    database = connect(choose(sources, wanted, others))
    if database.hint:
        noctra_env.warn(database.hint)
    if action == "tables":
        output(["name", "type", "rows"], [[one["name"], "view" if one["view"] else "table", None if one["rows"] is None else str(one["rows"])] for one in database.tables()], form)
    elif action == "query":
        columns, rows, more = database.query(rest[1], limit or 1000)
        output(columns, rows, form)
        if more:
            noctra_env.say(noctra_env.paint("2", "  " + t("db_more", len(rows))))
    elif action == "explain":
        output(*database.plan(rest[1]), form)
    else:
        tables = database.tables()
        table = next((one for one in tables if rest[1] in (one["name"], ".".join(one["path"]))), None)
        if not table:
            raise AgentError(t("db_no_table", single_line(rest[1])))
        names = [one["name"] for one in database.columns(table)]
        columns, rows = database.page(table, names, limit=limit or 20)
        output(columns or names, rows, form)
    return 0


if __name__ == "__main__":
    try:
        code = main(sys.argv[1:])
        sys.stdout.flush()
        sys.exit(code)
    except AgentError as failure:
        noctra_env.say("  " + noctra_env.paint("31", "✗ ") + str(failure))
        sys.exit(1)
    except BrokenPipeError:
        os.dup2(os.open(os.devnull, os.O_WRONLY), 1)
        sys.exit(141)
    except KeyboardInterrupt:
        sys.exit(130)
