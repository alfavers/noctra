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

    def connected(self):
        link = sqlite3.connect(self.path)
        link.executescript("""CREATE TABLE parts(a INTEGER, b TEXT, boss INTEGER REFERENCES parts, PRIMARY KEY(a, b));
            CREATE TABLE lines(id INTEGER PRIMARY KEY, x INTEGER, y TEXT, o INTEGER REFERENCES ORDERS, FOREIGN KEY(x, y) REFERENCES Parts);
            INSERT INTO parts VALUES(1, 'it''s', NULL), (1, 'b', NULL), (2, 'b', NULL);
            INSERT INTO lines VALUES(1, 1, 'it''s', 7), (2, 2, 'b', NULL), (3, NULL, 'b', 7);""")
        link.commit()
        link.close()

    def table(self, screen, name):
        screen.trail = []
        screen.load(next(one for one in screen.tables if one["name"] == name))
        self.wait(screen)

    def test_following_references(self):
        self.connected()
        screen = self.open()
        self.table(screen, "orders")
        self.assertIn("↗ user_id", self.text(screen))
        self.press(screen, "j", "l", "f")
        self.assertEqual((screen.table["name"], screen.rows[0][:2], len(screen.rows)), ("users", ["3", "100%_!"], 1))
        self.assertRegex(self.text(screen), r"orders › users +id = 3")
        # From there to all orders of this person, and back step by step to the same places.
        self.press(screen, "f")
        self.assertRegex(self.text(screen), r"← orders +user_id = 3 +150")
        self.press(screen, "\r")
        self.assertEqual((len(screen.rows), {row[1] for row in screen.rows}), (150, {"3"}))
        self.press(screen, "s", "s")
        self.assertEqual({row[1] for row in screen.rows}, {"3"})
        for w, h in ((20, 6), (40, 10), (69, 12), (300, 60)):
            self.text(screen, w, h)
        self.press(screen, "\x1b", "\x1b")
        self.assertEqual((screen.table["name"], screen.row, screen.column, len(screen.rows), screen.equal), ("orders", 1, 1, view.PAGE, []))
        self.press(screen, "\x1b")
        self.assertEqual((screen.pane, screen.trail), ("tables", []))

    def test_references_of_two_columns_and_without_a_name(self):
        self.connected()
        screen = self.open()
        self.table(screen, "lines")
        self.press(screen, "l", "l", "f")
        self.assertEqual((screen.table["name"], [row[:2] for row in screen.rows]), ("parts", [["1", "it's"]]))
        self.press(screen, "\x1b", "l", "f")
        self.assertEqual((screen.table["name"], screen.rows[0][0]), ("orders", "7"))
        # An empty reference leads nowhere, half of one as well.
        self.press(screen, "\x1b", "j", "f")
        self.assertEqual([one["table"]["name"] for one in screen.menu], ["parts"])
        self.press(screen, "\x1b", "j", "h", "f")
        self.assertEqual([one["table"]["name"] for one in screen.menu], ["orders"])
        self.assertTrue(all(len(one["pairs"]) in (1, 2) for one in screen.links))
        self.table(screen, "names")
        self.press(screen, "f")
        self.assertIn("No other table", self.text(screen))
        self.press(screen, ":", *"select 1", "\r", "f")
        self.assertIn("only in tables", self.text(screen))

    def test_values_in_a_condition(self):
        base = self.sqlite()
        for value, sql in (("5", "(\"a\" = '5' OR \"a\" = 5)"), ("007", "\"a\" = '007'"), ("it's", "\"a\" = 'it''s'"), (b"\0'", "\"a\" = X'0027'"), ("1;2", "\"a\" = '1;2'")):
            self.assertEqual(base.equals("a", value), sql)
        server = mock.Mock(quoted=base.quoted)
        self.assertEqual(db.Postgres.equals(server, "a", "x\\';ü"), "\"a\" = U&'x\\+00005c\\+000027\\+00003bü'")
        self.assertEqual(db.Postgres.equals(server, "a", "2027-01-01 10:00:00+01"), "\"a\" = '2027-01-01 10:00:00+01'")
        self.assertEqual(db.Postgres.equals(server, "a", "Jürgen"), "\"a\" = 'Jürgen'")
        self.assertEqual(db.MySQL.equals(db.MySQL.__new__(db.MySQL), "a", "x\\';"), "`a` = _utf8mb4 0x785c273b")
        self.assertEqual(db.MySQL.equals(db.MySQL.__new__(db.MySQL), "a", ""), "`a` = ''")

    def test_the_plan(self):
        screen = self.open()
        self.table(screen, "orders")
        self.press(screen, "/", *"open", "\r", "x")
        self.assertRegex(self.text(screen), r"SCAN orders[\s\S]*Yellow")
        self.press(screen, "x", ":", *"select * from users where id = 2", "\r", "x")
        self.assertRegex(self.text(screen), "SEARCH users")
        self.assertNotIn("Yellow", self.text(screen))
        for w, h in ((20, 6), (40, 10)):
            self.text(screen, w, h)
        for kind, row, bad in (("postgres", "  ->  Seq Scan on a", True), ("postgres", "Index Scan using b", False), ("sqlite", "SCAN a USING INDEX b", True), ("sqlite", "SCAN CONSTANTS", True), ("sqlite", "SCAN 2 CONSTANT ROWS", False), ("sqlite", "SCAN CONSTANT ROW", False), ("sqlite", "SCAN f VIRTUAL TABLE INDEX 0:M1", False), ("sqlite", "  SCAN a", True)):
            self.assertEqual(db.slow(kind, ["plan"], [row]), bad, row)
        self.assertTrue(db.slow("mysql", ["id", "type"], ["1", "ALL"]))
        self.assertRaises(db.AgentError, self.sqlite().plan, "pragma table_info(users)")
        self.assertRaises(db.AgentError, self.sqlite().plan, "explain select 1")

    def test_earlier_questions(self):
        screen = self.open()
        self.press(screen, "\x12")
        self.assertIn("No questions yet", self.text(screen))
        self.press(screen, "\r", "\x1b", ":", *"select 1", "\r", ":", "\x15", *"select 2", "\r", ":", "\x15", *" select 'secret'", "\r")
        self.assertEqual(stat.S_IMODE(screen.past.path.stat().st_mode), 0o600)
        self.assertNotIn("secret", screen.past.path.read_text())
        # Another window knows them too. The kept one stands at the top.
        screen = self.open()
        self.press(screen, ":", "\x12")
        self.assertEqual(screen.menu, ["select 2", "select 1"])
        self.press(screen, "j", "*")
        self.assertIn("★ select 1", self.text(screen))
        self.press(screen, "\r")
        self.assertEqual(screen.rows, [["1"]])
        self.press(screen, "\x12", "j", "x")
        self.assertEqual(screen.menu, ["select 1"])
        self.press(screen, "\x1b[C")
        self.assertEqual(screen.prompt[:2], ("sql", "select 1"))
        for i in range(db.MOST_PAST + 5):
            screen.past.add(f"select {i + 10}")
        self.assertEqual((len(screen.past.asked), screen.past.kept), (db.MOST_PAST, ["select 1"]))
        screen.past.path.write_text("[1]")
        self.assertEqual(db.Past(screen.source).all(), [])

    def test_into_a_file(self):
        screen = self.open()
        before = os.getcwd()
        self.addCleanup(os.chdir, before)
        os.chdir(self.root)
        self.table(screen, "orders")
        self.press(screen, "e")
        self.assertIn("orders.csv", self.text(screen))
        self.press(screen, "\r")
        self.assertIn("450 rows saved", self.text(screen))
        self.assertEqual((len((self.root / "orders.csv").read_text().splitlines()), stat.S_IMODE((self.root / "orders.csv").stat().st_mode)), (451, 0o600))
        # Nothing is overwritten.
        self.press(screen, "e")
        self.assertEqual(screen.prompt[1], "orders-2.csv")
        self.press(screen, "\x15", *"orders.csv", "\r")
        self.assertIn("already exists", self.text(screen))
        self.press(screen, "l", "f", "e", "\x15", *"one.json", "\r")
        self.assertEqual([one["id"] for one in json.loads((self.root / "one.json").read_text())], ["2"])
        self.press(screen, "e", "\x15", *"nowhere/x", "\r")
        self.assertIn("nowhere/x.csv", self.text(screen))
        with mock.patch.object(view, "MOST", 10):
            self.press(screen, ":", *"select * from orders", "\r", "e", "\x15", *"part", "\r")
        self.assertIn("Only the first 10", self.text(screen))
        self.assertEqual(len((self.root / "part.csv").read_text().splitlines()), 11)

    def test_back_while_and_after_something_runs(self):
        link = sqlite3.connect(self.path)
        link.executemany("INSERT INTO users(id, name) VALUES(?, ?)", [(i, f"user{i}") for i in range(4, 460)])
        link.commit()
        link.close()
        screen = self.open()
        self.table(screen, "users")
        # Both tables have a full page. What was cut for one row must not be shown for the other.
        self.press(screen, "f")
        screen.menu[0]["equal"] = []
        self.press(screen, "\r", "\r")
        self.assertIn("open", self.text(screen))
        self.press(screen, "\x1b", "\x1b", "\r")
        self.assertIn("Jürgen", self.text(screen))
        self.press(screen, "\x1b")
        self.table(screen, "orders")
        self.press(screen, "l")
        for keys in (("f", "\x7f"), ("f", "\x1b", "\x7f")):
            for key in keys:
                screen.key(key, 20)
            self.assertFalse(screen.busy)
            time.sleep(0.05)
            screen.listen()
            self.assertEqual((screen.table["name"], screen.names[1], len(screen.rows)), ("orders", "user_id", view.PAGE))
        screen.trail = [{name: getattr(screen, name) for name in screen.PLACE}]
        screen.key("G", 20)
        screen.key("\x7f", 20)
        time.sleep(0.05)
        screen.listen()
        self.text(screen)

    def test_an_order_counts_when_its_rows_are_here(self):
        screen = self.open()
        self.table(screen, "orders")
        self.press(screen, "l", "s")
        before = os.getcwd()
        self.addCleanup(os.chdir, before)
        os.chdir(self.root)
        (self.root / "there.csv").write_text("x")
        self.press(screen, "e", "\x15", *"there", "\r")
        self.assertEqual(screen.order, "user_id")
        self.press(screen, "e", "\x15", *"new", "\r")
        rows = [line.split(",")[1] for line in (self.root / "new.csv").read_text().splitlines()[1:]]
        self.assertEqual(rows, sorted(rows))
        screen.key("s", 20)
        screen.key("\x1b", 20)
        self.assertEqual((screen.order, screen.down), ("user_id", False))
        self.press(screen, "G", "G", "G")
        self.assertEqual(len({row[0] for row in screen.rows}), 450)
        for name in (".", "/", "..", "~", "sub/", str(self.root)):
            self.press(screen, "e", "\x15", *name, "\r")
            self.assertIn("Not a name", self.text(screen), name)
        # Also where nothing may be read, and with a name that is too long.
        closed = self.root / "closed"
        closed.mkdir(mode=0)
        self.addCleanup(closed.chmod, 0o700)
        for name in (f"{closed}/a/b", "ä" * 200):
            self.press(screen, "e", "\x15", *name, "\r")
            self.assertEqual(screen.note[0], "red" if os.getuid() or len(name) == 200 else screen.note[0])
        for key in "ss":
            screen.key(key, 20)
        self.wait(screen)
        self.assertEqual((screen.order, screen.down), (None, False))
        for key in "ss":
            screen.key(key, 20)
        self.wait(screen)
        self.assertEqual((screen.order, screen.down), ("user_id", True))
        # Half of a file does not stay.
        with mock.patch.object(db, "output", side_effect=OSError(28, "No space left")):
            self.press(screen, "e", "\x15", *"full", "\r")
        self.assertIn("No space", self.text(screen))
        self.assertFalse((self.root / "full.csv").exists())

    def test_what_is_refused_is_not_written_down(self):
        screen = self.open()
        self.press(screen, ":", *"alter user bob password 'hunter2'", "\r", ":", "\x15", *"select 5", "\r")
        self.assertNotIn("hunter2", screen.past.path.read_text())
        screen.past.keep("select 5")
        screen.past.add("select 6")
        self.assertEqual(self.open().history, ["select 5", "select 6"])

    def test_references_that_cannot_be_read(self):
        screen = self.open()
        self.table(screen, "orders")
        with mock.patch.object(screen.base, "links", side_effect=db.AgentError("too slow")):
            self.press(screen, "l", "f")
        self.assertIn("too slow", self.text(screen))
        # Whoever goes on in the meantime is not pulled away.
        for key in ("j", "\t"):
            screen.links = None
            screen.key("f", 20)
            screen.key(key, 20)
            self.wait(screen)
            self.assertEqual((screen.table["name"], screen.over, screen.links is None), ("orders", "", False))
        self.press(screen, "\t", "f")
        self.assertEqual(screen.table["name"], "users")

    def test_all_keys(self):
        screen = self.open()
        self.press(screen, "?")
        self.assertRegex(self.text(screen, 110, 30), r"f +connected[\s\S]*\^R +history")
        self.press(screen, "?")
        self.assertEqual(screen.over, "")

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
        self.assertIn("SCAN orders", self.run_it("explain", "select * from orders")[1])
        for wrong in (("explain",), ("show",), ("query",), ("list", "x"), ("--limit", "x"), ("--what",)):
            self.assertEqual(self.run_it(*wrong)[0], 2, wrong)
        with mock.patch.object(Screen, "tty", True):
            for form in ("--csv", "--json"):
                self.assertNotRegex(self.run_it("query", "select char(27) || '[2J' || char(155) || '2J'", form)[1], "[\x1b\x9b]")
        self.assertRaises(db.AgentError, self.run_it, "show", "nothing")
        self.assertRaises(db.AgentError, self.run_it, "tables", "--on", "nothing")


if __name__ == "__main__":
    unittest.main()
