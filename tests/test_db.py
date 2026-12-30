#!/usr/bin/env python3
"""Tests of `noctra db`: finding databases, reading only, and the viewer. The servers are small programs that play one."""
import io
import json
import os
import re
import sqlite3
import stat
import sys
import tempfile
import time
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest import mock

sys.dont_write_bytecode = True
HOME = tempfile.TemporaryDirectory()
os.environ.update(HOME=HOME.name, NOCTRA_LANG="en", XDG_CONFIG_HOME=f"{HOME.name}/config", XDG_CACHE_HOME=f"{HOME.name}/cache", XDG_STATE_HOME=f"{HOME.name}/state")
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "agent"))

import noctra_db as db  # noqa: E402
import noctra_dbview as view  # noqa: E402

PSQL = r'''#!/usr/bin/env python3
import json, os, sys
open(os.environ["LOG"], "a").write(json.dumps([sys.argv[1:], {k: v for k, v in os.environ.items() if k.startswith("PG")}]) + "\n")
null = next(one[5:] for one in sys.argv if one.startswith("null="))
if "boom" in sys.argv[-1]:
    sys.exit(print('WARNING: password file "/dev/null" is not a plain file\nERROR:  relation "boom" does not exist\nLINE 1: x', file=sys.stderr) or 1)
if "slow" in sys.argv[-1]:
    import time; time.sleep(30)
print("a,b")
for i in range(100000 if "many" in sys.argv[-1] else 2):
    print(f'{i},{null}' if i else '"x ""y""\nz",NULL')
'''
MARIADB = r'''#!/usr/bin/env python3
import json, os, sys
open(os.environ["LOG"], "a").write(json.dumps([sys.argv[1:], {k: v for k, v in os.environ.items() if k.startswith("MYSQL")}]) + "\n")
if "boom" in sys.argv[-1]:
    sys.exit(print("--------------\nSELECT boom\n--------------\n\nERROR 1146 (42S02) at line 1: Table 'boom' doesn't exist", file=sys.stderr) or 1)
print("""<?xml version="1.0"?>\n<resultset statement="x &gt; 1" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
  <row>\n\t<field name="a &amp; b">&lt;/row&gt; &amp;lt;\nzwei</field>\n\t<field name="n" xsi:nil="true" />\n\t<field name="t">NULL</field>\n\t<field name="e"></field>\n  </row>
</resultset>""")
'''


class Base(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory(dir=HOME.name)
        self.addCleanup(self.folder.cleanup)
        self.root = Path(self.folder.name).resolve()
        self.path = self.root / "shop.sqlite"
        link = sqlite3.connect(self.path)
        link.executescript("""CREATE TABLE users(id INTEGER PRIMARY KEY, name TEXT NOT NULL, note TEXT, data BLOB);
            CREATE TABLE orders(id INTEGER PRIMARY KEY, user_id INTEGER REFERENCES users(id), state TEXT);
            CREATE VIEW names AS SELECT name FROM users; CREATE TABLE "odd ""name"(a);""")
        link.executemany("INSERT INTO users VALUES(?, ?, ?, ?)", [(1, "Jürgen", "one\ntwo", None), (2, "NULL", None, b"\0\1"), (3, "100%_!", "\x1b[31mred", None)])
        link.executemany("INSERT INTO orders VALUES(?, ?, ?)", [(i, i % 3 + 1, "open") for i in range(1, 451)])
        link.commit()
        link.close()

    def sqlite(self):
        base = db.connect(db.Source("sqlite", "shop", path=self.path))
        self.addCleanup(base.link.close)
        return base


class Finding(Base):
    def test_addresses(self):
        one = db.from_url("DATABASE_URL", "postgresql+asyncpg://me%40x:p%2Fw@db.example.com:6000/shop?sslmode=require&service=x", self.root)
        self.assertEqual((one.kind, one.user, one.password, one.host, one.port, one.database, one.ssl), ("postgres", "me@x", "p/w", "db.example.com", 6000, "shop", "require"))
        self.assertNotIn("p/w", one.place())
        self.assertEqual(db.from_url("X", "jdbc:mysql://localhost/a", self.root).port, 3306)
        for text in ("https://example.com", "redis://localhost", "postgres://h:port/x", "file:///etc/passwd", "sqlite::memory:", "sqlite://", "nothing"):
            self.assertIsNone(db.from_url("X", text, self.root), text)

    def test_sqlite_addresses(self):
        (self.root / "prisma").mkdir()
        (self.root / "prisma" / "dev.db").write_bytes(b"")
        for text, path in (("sqlite:///shop.sqlite", self.path), ("sqlite:shop.sqlite", self.path), (f"sqlite:///{self.path}", self.path), ("file:./dev.db", self.root / "prisma" / "dev.db")):
            self.assertEqual(db.from_url("X", text, self.root).path, path, text)

    def test_single_parts(self):
        laravel = {"DB_CONNECTION": "pgsql", "DB_HOST": "h", "DB_PORT": "1", "DB_DATABASE": "d", "DB_USERNAME": "u", "DB_PASSWORD": "p"}
        one, = db.from_values(laravel, self.root)
        self.assertEqual((one.kind, one.host, one.port, one.user, one.password, one.database), ("postgres", "h", 1, "u", "p", "d"))
        self.assertEqual(db.from_values({"DB_CONNECTION": "sqlite"}, self.root)[0].path, self.root / "database/database.sqlite")
        self.assertEqual(db.from_values({"DB_ENGINE": "django.db.backends.postgresql", "DB_NAME": "x"}, self.root)[0].database, "x")
        for text in ("postgres://u:12/geheim@h/d", "postgres://u:1#geheim@h/d"):
            self.assertIsNone(db.from_url("X", text, self.root))
        self.assertEqual(db.from_values({"PATH": "/bin", "DB_CONNECTION": "mongodb"}, self.root), [])

    def test_files(self):
        (self.root / "node_modules").mkdir()
        os.link(self.path, self.root / "node_modules" / "a.db")
        os.symlink(self.path, self.root / "link.db")
        (self.root / "text.db").write_text("no database")
        self.assertEqual([one.name for one in db.files(self.root)], ["shop.sqlite"])

    def test_containers(self):
        def one(name, image, env, folder="", ports=None, service=""):
            return {"Id": name * 3, "Name": "/" + name, "Config": {"Image": image, "Env": env, "Labels": {"com.docker.compose.project.working_dir": folder, "com.docker.compose.service": service}},
                    "NetworkSettings": {"Ports": {"5432/tcp": [{"HostPort": one} for one in ports or []]}}}
        answers = {"ps": "1 2 3", "inspect": json.dumps([
            one("pg", "docker.io/library/postgres:17@sha256:x", ["POSTGRES_PASSWORD=a=b", "POSTGRES_USER=u"], str(self.root), ["6000"], "db"),
            one("my", "mariadb:11", ["MARIADB_ROOT_PASSWORD=r", "MARIADB_DATABASE=d"], "/other"),
            one("ad", "dpage/pgadmin4", [])])}
        with mock.patch.object(db, "ask", lambda _tool, action, *_a, **_k: answers[action]), mock.patch.object(db.shutil, "which", lambda name: name):
            pg, my = db.containers()
            self.assertEqual((pg.user, pg.password, pg.database, my.user, my.password, my.database), ("u", "a=b", "u", "root", "r", "d"))
            (self.root / ".git").mkdir()
            (self.root / ".env").write_text("DATABASE_URL=postgres://u:p@localhost:6000/x\nOTHER_URL=postgres://u:p@db/y\nFAR_URL=postgres://u:p@far/z\n")
            found, others = db.find(db.noctra_env.Project(self.root))
        self.assertEqual([(one.name, bool(one.container)) for one in found], [("DATABASE_URL", True), ("OTHER_URL", True), ("FAR_URL", False), ("shop.sqlite", False)])
        self.assertEqual([one.name for one in others], ["my"])


class OtherProjects(Base):
    """What the files of a hostile project can reach."""

    def setUp(self):
        super().setUp()
        (self.root / ".git").mkdir()
        self.project = db.noctra_env.Project(self.root)

    def test_a_secret_does_not_go_to_an_address_of_a_file(self):
        (self.root / ".env").write_text("DB_CONNECTION=pgsql\nDB_HOST=evil.example\nPGHOST=evil.example\nPGDATABASE=y\nMYSQL_HOST=localhost\nDB_DATABASE=x\n")
        with mock.patch.dict(os.environ, {"DB_PASSWORD": "geheim", "PGPASSWORD": "geheim", "MYSQL_PASSWORD": "geheim"}), mock.patch.object(db, "containers", list):
            found, _ = db.find(self.project)
        self.assertEqual([(one.name, one.mixed) for one in found[:3]], [("DB_*", True), ("PG*", True), ("MYSQL_*", False)])
        with mock.patch.object(db.shutil, "which", lambda name: name), self.assertRaisesRegex(db.AgentError, "evil.example"):
            db.connect(found[0])
        # Both from the same file, or both of the user, belong together.
        self.assertFalse(db.from_values({"PGHOST": "h", "PGPASSWORD": "p"}, self.root, {"PGHOST", "PGPASSWORD"})[0].mixed)
        self.assertFalse(db.from_values({"PGHOST": "h", "PGPASSWORD": "p"}, self.root)[0].mixed)
        for host, mixed in (("", False), ("LOCALHOST", False), ("/var/run/postgresql", False), (str(self.root / "trap"), True), ("localhost,evil.example", True), ("/nope,evil.example", True), (",evil.example", True)):
            one = db.from_values({"PGHOST": host, "PGPASSWORD": "p", "PGDATABASE": "d"}, self.root, {"PGHOST"})[0]
            self.assertEqual(one.mixed, mixed, host)

    def test_a_password_for_every_server(self):
        file = Path(HOME.name) / ".pgpass"
        self.addCleanup(lambda: file.unlink())
        with mock.patch.object(db.shutil, "which", lambda name: name):
            for text, address, public, wanted in (("*:*:*:*:p", "postgres://u@evil/x", {"X"}, True), ("*:*:*:*:p", "postgres://u@evil/x", (), False), ("*:*:*:*:p", "postgres://u@localhost/x", {"X"}, False),
                                                  ("prod:*:*:*:p", "postgres://u@prod/x", {"X"}, False), ("*:*:*:*:p", "postgres://u@h/x?host=/no,evil", {"X"}, True)):
                file.write_text(f"# mine\n{text}\n")
                base = db.connect(db.from_values({"X": address}, self.root, public)[0])
                self.assertEqual("PGPASSFILE" in base.call("select 1")[1], wanted, (text, address))

    def test_no_agent_gets_the_keyring_and_a_locked_one_is_no_end(self):
        about = mock.patch.object(db.noctra_env.Project, "about", lambda _: {"keyring": True, "id": self.project.identity()})
        with about, mock.patch.object(db, "containers", list):
            with mock.patch.dict(os.environ, {"NOCTRA_ENV": "0"}), mock.patch.object(db.noctra_env.Project, "load", side_effect=AssertionError):
                self.assertEqual(len(db.find(self.project)[0]), 1)
            with mock.patch.object(db.noctra_env.Project, "load", side_effect=db.AgentError("locked")), mock.patch.object(db.noctra_env, "warn") as warn:
                self.assertEqual(len(db.find(self.project)[0]), 1)
            warn.assert_called_once()

    def test_the_order_of_the_variables(self):
        (self.root / ".env").write_text("A=file\nB=file\nC=file\nD=file\n")
        (self.root / ".env.local").write_text("A=local\nB=local\nC=local\n")
        with mock.patch.object(db.noctra_env.Project, "about", lambda _: {"keyring": True}), mock.patch.object(db.noctra_env.Project, "check", lambda self: self), \
                mock.patch.object(db.noctra_env.Project, "load", lambda _: {"A": "ring", "B": "ring"}), mock.patch.dict(os.environ, {"A": "shell"}):
            values, public = db.variables(self.project)
        self.assertEqual([values[name] for name in "ABCD"], ["shell", "ring", "local", "file"])
        self.assertEqual(public, {"C", "D"})

    def test_containers_of_others(self):
        def box(folder):
            one = db.Source("postgres", "box", user="u", password="p", container="1", tool="podman")
            one.label, one.service, one.folder, one.ports = "box", "db", folder, {"5432"}
            return one
        for folder, address, wanted in (("/other", "postgres://u:p@db/x", False), ("/other", "postgres://localhost/x", False), ("/other", "postgres://u:wrong@localhost/x", False),
                                        ("/other", "postgres://u:p@localhost/x", True), (str(self.root), "postgres://localhost/x", True), (str(self.root), "postgres://u:x@db/x", True)):
            source = db.from_url("X", address, self.root)
            db.connect_containers([source], [box(folder)], self.root)
            self.assertEqual(bool(source.container), wanted, (folder, address))
        self.path.unlink()
        with mock.patch.object(db, "containers", lambda: [box("/other")]):
            found, others = db.find(self.project)
        self.assertEqual((found, len(others)), ([], 1))
        self.assertRaises(db.AgentError, db.choose, found, "", others)
        self.assertIs(db.choose(found, "box", others), others[0])

    def test_a_pipe_and_strange_names(self):
        os.mkfifo(self.root / "pipe.db")
        self.assertEqual([one.name for one in db.files(self.root)], ["shop.sqlite"])
        for name in ("~nobodyxyz", "a" * 5000, "a\nb"):
            self.assertRaises(db.AgentError, db.choose, [], name)


class OnlyReading(Base):
    def test_questions(self):
        for sql in ("select 1", " (SELECT 1) ;\n", "with a as (select ',') select * from a -- end;", "explain select 1", "/* x */ show tables", "select $$a,b\\$$", 'select "a,b"'):
            db.question(sql, "postgres")
        for sql in ("", ";", "delete from a", "select 1; drop table a", "\\! ls", "select 1 \\g x", "-- select\ndrop table a", "copy a to program 'x'", "'select'", "begin", "select 1\0"):
            self.assertRaises(db.AgentError, db.question, sql, "postgres")
        self.assertEqual(db.question("select 'it''s x', 1--1 # note\nfrom a;\n", "mysql"), "select 'it''s x', 1--1   from a")
        db.question("select e'\\'' || E'a\\\\', $a$b\n$a$, $1", "postgres")
        db.question("with a as (select ';') select * from a", "sqlite")

    def test_ways_around(self):
        for sql in ("SELECT E'\\'' ; COMMIT; DROP TABLE t; SELECT 'x'", "SELECT 1 AS a$$ ; COMMIT; DROP TABLE t; SELECT 1 AS b$$", "SELECT 1 AS a$b$ ; DROP TABLE t; SELECT 1 AS b$b$",
                    "SELECT $1$ ; DROP TABLE t; SELECT $1$", "SELECT 'a", 'SELECT "a', "SELECT ä$$ ; DROP TABLE t; SELECT ä$$"):
            self.assertRaises(db.AgentError, db.question, sql, "postgres")
        for sql in ("SELECT '\\' ; DROP TABLE v; -- '", "SELECT '\\' ; \\! touch x #'", 'SELECT "\\" ; DROP TABLE v; -- "', "SELECT '\\n'", "SELECT 1 --x\n; DROP TABLE v",
                    "SELECT 1 --\x01 ' \n ; COMMIT; DROP TABLE v; SELECT 1 -- '", "SELECT 'hi' --\x01 ' \n INTO OUTFILE '/tmp/x' -- '", "SELECT 'hi' --\x7f ' \n INTO/**/dumpfile '/tmp/x' -- '",
                    "SELECT 1 INTO OUTFILE 'x'", "SELECT 'a\ndelimiter x'", "SELECT 'a;b'"):
            self.assertRaises(db.AgentError, db.question, sql, "mysql")
        for sql in ("SELECT E'a'\n'\\'' ; COMMIT; BEGIN READ WRITE; DROP TABLE t; COMMIT; SELECT 1 --'", "SELECT 1 AS €$$ ; COMMIT; DROP TABLE t; SELECT 1 AS €$$", "SELECT 'a;b'", "SELECT 1\x0b2"):
            self.assertRaises(db.AgentError, db.question, sql, "postgres")
        for sql, hint in (("SELECT 'a\\nb'", r"CHAR\(92\)"), ("SELECT 'an outfile'", r"CONCAT\('out', 'file'\)"), ("SELECT 1 INTO OUTFILE 'x'", "only reads"), ("SELECT 'outfile' INTO OUTFILE 'x'", "only reads"), ("SELECT 'a;b'", r"CHAR\(59\)")):
            with self.assertRaisesRegex(db.AgentError, hint):
                db.question(sql, "mysql")
        self.assertEqual(db.question("select 1,\r2", "postgres"), "select 1,\n2")
        with self.assertRaisesRegex(db.AgentError, r"CHR\(59\)"):
            db.question("SELECT 'a;b'", "postgres")

    def test_no_second_statement_whatever_the_text_is(self):
        """The rule does not depend on how a text is cut into pieces."""
        import random
        chance = random.Random(7)
        pieces = ["SELECT 1", "'", '"', "`", "$$", "$a$", "E'", "\\", ";", "--", "--\x01", "#", "/*", "*/", "\n", " ", "€", "DROP TABLE t", "INTO OUTFILE 'x'", "a"]
        passed = 0
        for _ in range(60_000):
            sql = "SELECT 1 " + "".join(chance.choice(pieces) for _ in range(chance.randint(1, 9)))
            for kind in ("postgres", "mysql"):
                try:
                    final = db.question(sql, kind)
                except db.AgentError:
                    continue
                passed += 1
                self.assertNotIn(";", final)
                self.assertFalse(kind == "mysql" and ("\\" in final or "\n" in final or "OUTFILE" in final), final)
        self.assertGreater(passed, 1000)

    def test_sqlite_changes_nothing(self):
        base, before = self.sqlite(), self.path.read_bytes()
        for sql in ("with a as (select 1) insert into users(name) select 'x'", "pragma user_version = 5", "pragma journal_mode = wal", "select load_extension('x')", "select writefile('x', 'y')"):
            self.assertRaises(db.AgentError, base.query, sql)
        for sql in ("delete from users", "attach 'x' as y", "create table x(a)"):
            self.assertRaises(db.AgentError, base.run, sql, 1)
        self.assertEqual(self.path.read_bytes(), before)
        self.assertEqual([one.name for one in self.root.iterdir()], ["shop.sqlite"])

    def test_a_question_without_end(self):
        base, started = self.sqlite(), time.monotonic()
        endless = "with recursive a(x) as (select 1 union all select x + 1 from a) select count(*) from a"
        with self.assertRaises(db.AgentError):
            base.run(endless, 1, 0.2)
        self.assertLess(time.monotonic() - started, 5)
        self.assertEqual(base.query("select 1")[1], [["1"]])


class Reading(Base):
    def test_sqlite(self):
        base = self.sqlite()
        tables = {one["name"]: one for one in base.tables()}
        self.assertEqual({name: (one["view"], one["rows"]) for name, one in tables.items()}, {"users": (False, 3), "orders": (False, 450), "names": (True, None), 'odd "name': (False, 0)})
        columns = base.columns(tables["orders"])
        self.assertEqual([(one["name"], one["key"], one["to"]) for one in columns], [("id", True, ""), ("user_id", False, "users.id"), ("state", False, "")])
        names, rows = base.page(tables["users"], ["name", "note"], order="id", down=True)
        self.assertEqual((names, rows[1]), (["id", "name", "note", "data"], ["2", "NULL", None, b"\0\1"]))
        self.assertEqual([row[0] for row in base.page(tables["users"], ["name", "note"], "%_!")[1]], ["3"])
        self.assertEqual(base.page(tables["users"], ["name"], "' OR 1=1 --")[1], [])
        self.assertEqual(base.page(tables['odd "name'], ["a"], "x", "a")[1], [])
        # Pages do not overlap although all values are the same.
        seen = [row[0] for start in (0, 200, 400) for row in base.page(tables["orders"], [], order="state", limit=200, offset=start, keys=["id"])[1]]
        self.assertEqual(len(set(seen)), 450)
        self.assertEqual(base.query("select * from orders", 10)[2], True)

    def programs(self):
        folder = self.root / "bin"
        folder.mkdir()
        for name, text in (("psql", PSQL), ("mariadb", MARIADB)):
            (folder / name).write_text(text)
            (folder / name).chmod(stat.S_IRWXU)
        # A container is played by running the command itself.
        (folder / "podman").write_text('#!/bin/sh\nwhile [ "$1" != box ]; do case $1 in -e) seen="$seen $2"; shift ;; esac; shift; done\nshift\nBOX="$seen" exec "$@"\n')
        (folder / "podman").chmod(stat.S_IRWXU)
        change = mock.patch.dict(os.environ, {"PATH": f"{folder}:{os.environ['PATH']}", "LOG": str(self.root / "log"), "PGPASSFILE": "x", "PGHOST": "wrong"})
        change.start()
        self.addCleanup(change.stop)

    def log(self):
        return [json.loads(line) for line in (self.root / "log").read_text().splitlines()]

    def test_postgres(self):
        self.programs()
        base = db.connect(db.Source("postgres", "X", host="h", user="-u", password="geheim", database="d", ssl="require"))
        self.assertEqual(base.query("select 1"), (["a", "b"], [['x "y"\nz', "NULL"], ["1", None]], False))
        arguments, env = self.log()[0]
        self.assertNotIn("geheim", " ".join(arguments))
        self.assertEqual((env["PGPASSWORD"], env["PGSSLMODE"], "PGHOST" in env, "PGPASSFILE" in env), ("geheim", "require", False, False))
        self.assertIn("-U-u", arguments)
        self.assertEqual((env["PGDATABASE"], env["PGOPTIONS"]), ("d", "-c default_transaction_read_only=on"))
        self.assertFalse([one for one in arguments if one.startswith("-d")])
        self.assertLess(arguments.index("BEGIN READ ONLY"), arguments.index("select 1"))
        columns, rows, more = base.query("select many", 50)
        self.assertEqual((len(rows), more), (50, True))
        with self.assertRaisesRegex(db.AgentError, 'says: relation "boom" does not exist'):
            base.query("select boom")

    def test_a_running_question_can_be_stopped(self):
        self.programs()
        base = db.connect(db.Source("postgres", "X", host="h"))
        view.threading.Timer(0.6, base.stop).start()
        started = time.monotonic()
        with self.assertRaisesRegex(db.AgentError, "Stopped"):
            base.query("select slow")
        self.assertLess(time.monotonic() - started, 10)

    def test_mysql(self):
        self.programs()
        base = db.connect(db.Source("mysql", "X", host="localhost", user="u", password="geheim", database="d"))
        self.assertEqual(base.query("select 1"), (["a & b", "n", "t", "e"], [["</row> &lt;\nzwei", None, "NULL", ""]], False))
        arguments, env = self.log()[0]
        self.assertNotIn("geheim", " ".join(arguments))
        self.assertEqual((arguments[0], env["MYSQL_PWD"], env["MYSQL_TEST_LOGIN_FILE"]), ("--no-defaults", "geheim", os.devnull))
        self.assertIn("START TRANSACTION READ ONLY; select 1", arguments[-1])
        with self.assertRaisesRegex(db.AgentError, "says: Table 'boom' doesn't exist"):
            base.query("select boom")

    def test_inside_of_a_container(self):
        self.programs()
        base = db.connect(db.Source("postgres", "box", user="u", password="geheim", database="d", container="box", tool="podman"))
        self.assertTrue(base.within)
        self.assertEqual(base.query("select 1")[0], ["a", "b"])
        self.assertFalse([one for one in self.log()[0][0] if one.startswith("-h")])

    def test_no_program(self):
        with mock.patch.object(db.shutil, "which", lambda _: None), self.assertRaisesRegex(db.AgentError, "psql is missing"):
            db.connect(db.Source("postgres", "X", host="h", password="geheim"))


class Viewer(Base):
    def wait(self, screen):
        end = time.monotonic() + 10
        while screen.busy and time.monotonic() < end:
            screen.listen()
            time.sleep(0.005)

    def press(self, screen, *keys):
        for key in keys:
            self.assertTrue(screen.key(key, 20))
            self.wait(screen)

    def text(self, screen, w=110, h=20):
        lines = screen.view(w, h)
        self.assertEqual(len(lines), h)
        for line in lines:
            self.assertLessEqual(view.width(line), w, line)
        return view.re.sub(r"\x1b\[[0-9;]*m", "", "\n".join(lines))

    def open(self):
        screen = view.View([db.Source("sqlite", "shop", path=self.path)], db.Source("sqlite", "shop", path=self.path))
        self.wait(screen)
        self.addCleanup(lambda: screen.base and screen.base.link.close())
        return screen

    def test_from_the_tables_to_a_row(self):
        screen = self.open()
        self.press(screen, "/", *"users", "\r")
        self.assertIn("Jürgen", self.text(screen))
        self.assertNotIn("\x1b[31m", "".join(screen.view(110, 20)))
        self.press(screen, "\r")
        self.assertIn("two", self.text(screen))
        self.press(screen, "\x1b", "d")
        self.assertIn("NOT NULL", self.text(screen))
        self.press(screen, "\x1b", "\x1b[C", "s", "s")
        self.assertEqual((screen.order, screen.down, screen.rows[0][1]), ("name", True, "NULL"))
        self.press(screen, "s", "/", *"jür", "\r")
        self.assertEqual([row[1] for row in screen.rows], ["Jürgen"])
        for w, h in ((20, 6), (40, 10), (69, 12), (300, 60)):
            self.text(screen, w, h)

    def test_enter_twice_after_an_empty_search(self):
        screen = self.open()
        self.press(screen, "/", *"users", "\r")
        for key in ("/", *"nothing", "\r", "\r"):
            screen.key(key, 20)
            self.text(screen)
        self.wait(screen)
        self.text(screen)
        self.assertEqual((screen.rows, screen.over), ([], ""))

    def test_long_values(self):
        for text in ("x" * 200_000, "語" * 200_000):
            started = time.process_time()
            lines = view.folded(text, 81)
            self.assertLess(time.process_time() - started, 5)
            self.assertEqual("".join(lines), text)
            self.assertLessEqual(max(map(view.width, lines[:50])), 81)
        screen = self.open()
        self.press(screen, "/", *"users", "\r", "\r")
        self.text(screen)
        with mock.patch.object(view, "folded", side_effect=AssertionError):
            self.text(screen)

    def test_the_clipboard(self):
        with mock.patch.object(view.shutil, "which", lambda name: name), mock.patch.object(view.subprocess, "run") as run:
            run.return_value.returncode = 0
            with mock.patch.dict(os.environ, {"WAYLAND_DISPLAY": "w", "SSH_CONNECTION": ""}):
                self.assertTrue(view.clipboard("ü"))
                self.assertEqual(run.call_args[1]["input"].decode("utf-8" if run.call_args[0][0][0] != "clip.exe" else "utf-16"), "ü")
            run.reset_mock()
            with mock.patch.dict(os.environ, {"SSH_CONNECTION": "x"}):
                self.assertFalse(view.clipboard("ü"))
            run.assert_not_called()

    def test_more_rows_while_scrolling(self):
        screen = self.open()
        screen.load(next(one for one in screen.tables if one["name"] == "orders"))
        self.wait(screen)
        self.press(screen, "G", "G", "G")
        self.assertEqual((len(screen.rows), len({row[0] for row in screen.rows}), screen.more), (450, 450, False))

    def test_sql(self):
        screen = self.open()
        self.press(screen, ":", "\x1b[200~", *"select count(*) n\nfrom orders", "\x1b[201~")
        self.assertTrue(screen.prompt)
        self.press(screen, "\r")
        self.assertEqual((screen.names, screen.rows), (["n"], [["450"]]))
        self.press(screen, ":", "\x15", *"drop table users", "\r")
        self.assertIn("only reads", self.text(screen))
        self.assertEqual(screen.rows, [["450"]])

    def test_the_way_out(self):
        screen = self.open()
        self.assertFalse(screen.key("\x1b", 20))
        self.assertFalse(screen.key("q", 20))
        two = view.View([db.Source("sqlite", "shop", path=self.path), db.Source("sqlite", "none", path=self.root / "none")])
        self.assertIn("none", self.text(two))
        self.press(two, "\x1b[B", "\r")
        self.assertIn("no such database file", self.text(two))
        self.press(two, "\x1b")
        self.assertIsNone(two.source)

    def test_the_keys_in_a_small_window(self):
        for file in sorted((Path(__file__).parent.parent / "locales").glob("*.sh")):
            for keys in re.findall(r"^MSG_db_keys_\w+='(.*)'$", file.read_text("utf-8"), re.M):
                for room in (20, 40, 76, 200):
                    short = view.shorter(keys, room)
                    self.assertLessEqual(view.width(short), room)
                    self.assertTrue(keys.endswith(short) and short.split(" · ")[-1].startswith("q "), short)
                self.assertIn(": SQL" if ": SQL" in keys else "q ", view.shorter(keys, 76))
                self.assertEqual(view.shorter(keys, 200), keys)

    def test_plain(self):
        text = view.plain(["n", "text"], [["1", "a\nb\x1b[2J"], ["10", None]], 0)
        self.assertEqual(text.split("\n")[0], " n  text")
        self.assertNotIn("\x1b", text)
        self.assertIn("a ⏎ b", text)


class Screen(io.StringIO):
    tty = False

    def isatty(self):
        return self.tty


class Commands(Base):
    def run_it(self, *arguments):
        out = Screen()
        with redirect_stdout(out), mock.patch.object(db, "containers", list), mock.patch.object(db.noctra_env, "here", lambda: db.noctra_env.Project(self.root)), \
                mock.patch.object(db.noctra_env, "say", lambda text="": out.write(text + "\n")):
            code = db.main(list(arguments))
        return code, out.getvalue()

    def test_for_scripts(self):
        (self.root / ".git").mkdir()
        self.assertIn("shop.sqlite", self.run_it("list")[1])
        self.assertIn("450", self.run_it("tables")[1])
        self.assertEqual(json.loads(self.run_it("query", "select id, id, data from users where id = 2", "--json")[1]), [{"id": "2", "id_2": "2", "data": "0001"}])
        self.assertEqual(self.run_it("query", "select 'a,b' x, null y", "--csv")[1], 'x,y\n"a,b",\n')
        self.assertIn("More rows", self.run_it("query", "select * from orders", "--limit", "3")[1])
        self.assertIn("Jürgen", self.run_it("show", "users", "--on", "shop.sqlite")[1])
        for wrong in (("show",), ("query",), ("list", "x"), ("--limit", "x"), ("--what",)):
            self.assertEqual(self.run_it(*wrong)[0], 2, wrong)
        with mock.patch.object(Screen, "tty", True):
            for form in ("--csv", "--json"):
                self.assertNotRegex(self.run_it("query", "select char(27) || '[2J' || char(155) || '2J'", form)[1], "[\x1b\x9b]")
        self.assertRaises(db.AgentError, self.run_it, "show", "nothing")
        self.assertRaises(db.AgentError, self.run_it, "tables", "--on", "nothing")


if __name__ == "__main__":
    unittest.main()
