"""Variables of a project, with stand-ins for the keyrings of Linux, macOS and Windows."""
import json
import os
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "agent"))
sys.dont_write_bytecode = True
os.environ["DBUS_SESSION_BUS_ADDRESS"] = "disabled:"
import noctra_env as env  # noqa: E402

# One program for both, as strict as the real ones: limits of the input, exit codes, and every call is written down.
FAKE = f"""#!{sys.executable}
import os, re, sys
from pathlib import Path
store = Path(os.environ["FAKE_STORE"]); args = sys.argv[1:]
with open(store / "calls", "a") as out: out.write(" ".join(args) + "\\n")
if (store / "locked").exists():
    print("Cannot get secret of a locked object", file=sys.stderr); sys.exit(1)
if Path(sys.argv[0]).name == "secret-tool":
    file = store / args[args.index("account") + 1]
    if args[0] == "store": file.write_text(sys.stdin.read()[:8192])
    elif args[0] == "lookup":
        if not file.exists(): sys.exit(1)
        sys.stdout.write(file.read_text())
    else: file.unlink(missing_ok=True)
elif args == ["-i"]:
    line = sys.stdin.readline()[:4095]
    found = re.search(r'-a "([^"]*)" -l "[^"]*" -w "([^"]*)"', line)
    if found: (store / found[1]).write_text(found[2])
else:
    file = store / args[args.index("-a") + 1]
    if not file.exists():
        print("security: The specified item could not be found in the keychain.", file=sys.stderr); sys.exit(44)
    if args[0].startswith("find"): print(file.read_text())
    else: file.unlink()
"""


class Base(unittest.TestCase):
    system = "Linux"

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.home = Path(folder.name).resolve()
        self.store, self.root = self.home / "store", self.home / "shop"
        for path in (self.store, self.root / ".git", self.root / "sub", self.home / "bin"):
            path.mkdir(parents=True)
        for name in ("secret-tool", "security"):
            (self.home / "bin" / name).write_text(FAKE)
            (self.home / "bin" / name).chmod(0o755)
        for patch in (mock.patch.dict(os.environ, {"HOME": str(self.home), "XDG_CONFIG_HOME": str(self.home / "config"), "FAKE_STORE": str(self.store),
                                                   "PATH": f"{self.home / 'bin'}{os.pathsep}{os.environ['PATH']}", "NOCTRA_YES": "1"}),
                      mock.patch.object(env.platform, "system", lambda: self.system)):
            patch.start()
            self.addCleanup(patch.stop)
        for name in ("NOCTRA_ENV", "WSL_DISTRO_NAME", "KEY", "BIG"):
            os.environ.pop(name, None)
        self.project = env.Project(self.root)

    def entries(self):
        return sorted(one.name for one in self.store.iterdir() if one.name not in ("calls", "locked"))


class Store(Base):
    def test_values_come_back(self):
        for values in ({"A": "1"}, {"A": "äöü ' \" $x `\n\\n", "KEY": "-----BEGIN\nx\n"}, {"BIG": os.urandom(20_000).hex()}, {"B": "2"}):
            self.project.save(values)
            self.assertEqual(env.Project(self.root).load(), values)
            self.assertTrue(self.project.about()["keyring"])
        self.assertEqual(len(self.entries()), 1, "old pieces stay behind")
        self.project.save({})
        self.assertEqual((self.entries(), self.project.load(), self.project.mark.exists()), ([], {}, False))

    def test_no_value_in_a_command_line(self):
        self.project.save({"KEY": "hunter2-hunter2", "BIG": os.urandom(5000).hex()})
        head = (self.store / self.project.key).read_text()
        calls = (self.store / "calls").read_text()
        self.assertNotIn("hunter2", calls)
        self.assertNotIn(head, calls)
        self.assertNotIn("hunter2", "".join(file.read_text() for file in (self.home / "config").rglob("*") if file.is_file()))

    def test_a_locked_keyring_loses_nothing(self):
        self.project.save({"A": "1"})
        (self.store / "locked").touch()
        if self.system == "Linux":
            for action in (lambda: self.project.load(), lambda: self.project.save({"B": "2"}), lambda: env.merge(self.project, {"B": "2"})):
                self.assertRaises(env.AgentError, action)
        (self.store / "locked").unlink()
        self.assertEqual(self.project.load(), {"A": "1"})
        # The real keyring of GNOME says only that it found nothing.
        with mock.patch.object(env.Keyring, "get", lambda *_: None):
            for action in (lambda: self.project.load(), lambda: env.merge(self.project, {"B": "2"})):
                self.assertRaises(env.Missing, action)
        self.assertEqual(self.project.load(), {"A": "1"})

    def test_an_entry_deleted_by_hand(self):
        self.project.save({"A": "1"})
        (self.store / self.project.key).unlink()
        with mock.patch.object(env.agent, "project_root", lambda: self.root), mock.patch.object(env, "say"):
            self.assertEqual(env.main(["clear"]), 0)
        self.assertEqual(self.project.load(), {})

    def test_a_computer_without_a_keyring_points_to_the_file(self):
        answer = subprocess.CompletedProcess([], 1, "", "secret-tool: The name org.freedesktop.secrets was not provided by any .service files")
        with mock.patch.object(env.Keyring, "run", lambda *a, **k: answer), self.assertRaises(env.AgentError) as caught:
            self.project.load()
        self.assertEqual(str(caught.exception), env.t("env_no_keyring"))

    def test_a_stop_while_saving_keeps_the_old_values(self):
        old = {"BIG": os.urandom(5000).hex()}
        self.project.save(old)
        put, count = env.Keyring.put, []

        def stop(ring, name, text):
            count.append(name)
            if len(count) == 3:
                raise KeyboardInterrupt
            put(ring, name, text)
        with mock.patch.object(env.Keyring, "put", stop), self.assertRaises(KeyboardInterrupt):
            self.project.save({"BIG": os.urandom(9000).hex()})
        self.assertEqual(env.Project(self.root).load(), old)

    def test_damaged(self):
        for text in ("x", "1.%%%", "1.AAAA", "2.ab.2", "2.ab.x"):
            (self.store / self.project.key).write_text(text)
            self.assertRaises(env.Broken, self.project.load)
        with mock.patch.object(env.agent, "project_root", lambda: self.root), mock.patch.object(env, "say"):
            self.assertEqual(env.main(["clear"]), 0)
        self.assertEqual(self.entries(), [])

    def test_too_much(self):
        self.assertRaises(env.AgentError, self.project.save, {"BIG": "x" * env.MOST})


    def test_two_windows(self):
        big = [{"BIG": os.urandom(6000).hex()} for _ in range(2)]
        self.project.save(big[0])
        get, reader = env.Keyring.get, env.Project(self.root)

        def late(ring, name):
            found = get(ring, name)
            if ring is reader.ring and name == reader.key and not late.done:
                late.done = True
                self.project.save(big[1])
            return found
        late.done = False
        with mock.patch.object(env.Keyring, "get", late):
            self.assertEqual(reader.load(), big[1])

    def test_without_the_note_nothing_is_overwritten(self):
        self.project.save({"A": "1"})
        self.project.mark.unlink()
        get, put, locked = env.Keyring.get, env.Keyring.put, [True]

        def unlock(ring, name, text):
            locked.clear()
            put(ring, name, text)
        with mock.patch.object(env.Keyring, "get", lambda ring, name: None if locked else get(ring, name)), mock.patch.object(env.Keyring, "put", unlock):
            env.merge(self.project, {"B": "2"})
        self.assertEqual(self.project.load(), {"A": "1", "B": "2"})
        self.assertEqual(len(self.entries()), 1)
        self.project.mark.write_text("broken")
        self.assertTrue(self.project.about()["keyring"])

    def test_a_failed_first_save_expects_nothing(self):
        with mock.patch.object(env.Keyring, "put", side_effect=env.AgentError("no")), self.assertRaises(env.AgentError):
            self.project.save({"A": "1"})
        self.assertEqual((self.project.load(), self.project.mark.exists()), ({}, False))


class StoreMac(Store):
    system = "Darwin"


class Windows(Base):
    def test_windows_encrypts(self):
        def run(script, text):
            return text[::-1]
        with mock.patch.object(env.WindowsKeys, "program", lambda: "powershell.exe"), mock.patch.object(env.WindowsKeys, "run", run):
            values = {"BIG": os.urandom(9000).hex()}
            self.project.save(values)
            self.assertEqual(env.Project(self.root).load(), values)
            keys = self.home / "config/noctra/keys"
            self.assertTrue(all(file.stat().st_mode & 0o077 == 0 for file in keys.iterdir()))
            self.project.save({})
            self.assertEqual(list(keys.iterdir()), [])


class Files(Base):
    def test_another_project_at_the_same_place(self):
        for git in (True, False):
            with self.subTest(git=git):
                if not git:
                    (self.root / ".git").rename(self.home / "away")
                    self.project.note()
                self.project.save({"A": "1"})
                self.assertIs(self.project.check(), self.project)
                self.root.rename(self.home / f"old{git}")
                (self.root / ".git" if git else self.root).mkdir(parents=True)
                with mock.patch.dict(os.environ, {"NOCTRA_YES": "1"}), open(os.devnull) as nothing, mock.patch.object(env.sys, "stdin", nothing):
                    self.assertRaises(env.AgentError, self.project.check)
                # An answer is needed, NOCTRA_YES is none.
                screen = mock.Mock(isatty=lambda: True)
                with mock.patch.dict(os.environ, {"NOCTRA_YES": "1"}), mock.patch.object(env, "say"), \
                        mock.patch.object(env.sys, "stderr"), mock.patch.object(env.sys, "stdin", screen):
                    screen.readline = lambda: "n\n"
                    self.assertRaises(env.AgentError, self.project.check)
                    screen.readline = lambda: "y\n"
                    self.project.check()
                self.assertEqual(self.project.about()["id"], self.project.identity())

    def test_the_same_project_is_not_asked(self):
        git = self.root / ".git"
        git.rename(self.home / "away")
        self.project.save({"A": "1"})
        with mock.patch.object(env.Project, "ask", side_effect=AssertionError):
            git.mkdir()  # git init after saving
            self.project.check()
            git.chmod(0o555)  # A .git of somebody else
            self.project.note()
            self.project.check()
            git.chmod(0o755)
            self.project.note()
            self.assertTrue(self.project.about()["id"].startswith("git:"))
            self.project.mark.unlink()
            self.assertEqual(self.project.check().load(), {"A": "1"})
        # Without the note and without the mark nobody knows whose variables these are.
        (git / "noctra-project").unlink()
        with open(os.devnull) as nothing, mock.patch.object(env.sys, "stdin", nothing):
            self.assertRaises(env.AgentError, self.project.check().load)

    def test_a_stop_while_saving_leaves_no_pieces(self):
        big, put = {"BIG": os.urandom(6000).hex()}, env.Keyring.put
        for stop_at in (1, 2, 3):
            calls = []

            def stopped(ring, name, text):
                put(ring, name, text)
                calls.append(name)
                if len(calls) == stop_at:
                    raise KeyboardInterrupt
            with mock.patch.object(env.Keyring, "put", stopped), self.assertRaises(KeyboardInterrupt):
                self.project.save(big)
            self.assertEqual(self.entries(), [])

    def test_a_mark_of_another_folder(self):
        self.project.save({"A": "1"})
        mark = self.root / ".git" / "noctra-project"
        mine = mark.read_text()
        self.project.mark.unlink()
        with open(os.devnull) as nothing, mock.patch.object(env.sys, "stdin", nothing):
            mark.write_text("f" * 16 + "\n")
            self.assertRaises(env.AgentError, self.project.check().load)
            mark.write_text(mine)
            self.assertEqual(self.project.check().load(), {"A": "1"})
        # An entry of 1.25.0 has no mark at its end.
        entry = self.store / self.project.key
        entry.write_text(".".join(entry.read_text().split(".")[:2]))
        self.assertEqual(self.project.check().load(), {"A": "1"})

    def test_an_interrupted_cleaning_leaves_no_old_secrets(self):
        big, drop = {"BIG": os.urandom(6000).hex()}, env.Keyring.drop
        for new in ({"A": "1"}, {}):
            for stop_at in (1, 2, 3):
                self.project.save(big)
                calls = []

                def stopped(ring, name):
                    calls.append(name)
                    if len(calls) == stop_at:
                        raise KeyboardInterrupt
                    drop(ring, name)
                with mock.patch.object(env.Keyring, "drop", stopped), self.assertRaises(KeyboardInterrupt):
                    self.project.save(new)
                if new:
                    self.assertEqual((self.project.load(), len(self.entries())), (new, 1))
                self.project.save({})
                self.assertEqual(self.entries(), [])

    def test_a_stop_right_after_the_new_entry_leaves_no_old_secrets(self):
        put = env.Keyring.put
        for new in ({"A": "1"}, {"BIG": os.urandom(6000).hex()}):
            self.project.save({"BIG": os.urandom(6000).hex()})

            def stopped(ring, name, text):
                put(ring, name, text)
                if name == self.project.key:
                    raise KeyboardInterrupt
            with mock.patch.object(env.Keyring, "put", stopped), self.assertRaises(KeyboardInterrupt):
                self.project.save(new)
            self.assertEqual(self.project.load(), new)
            self.assertEqual(len(self.entries()), 1 + len(self.project.pieces(self.project.keyring().get(self.project.key))))

            # And right before it: the old entry stays, the new pieces go.
            def early(ring, name, text):
                if name == self.project.key:
                    raise KeyboardInterrupt
                put(ring, name, text)
            with mock.patch.object(env.Keyring, "put", early), self.assertRaises(KeyboardInterrupt):
                self.project.save({"NEXT": os.urandom(6000).hex()})
            self.assertEqual(self.project.load(), new)
            self.assertEqual(len(self.entries()), 1 + len(self.project.pieces(self.project.keyring().get(self.project.key))))

    def test_entries_can_be_read_by_1_25_0(self):
        for new in ({"A": "1"}, {"BIG": os.urandom(6000).hex()}):
            self.project.save(new)
            head = self.project.keyring().get(self.project.key)
            kind, _, rest = head.partition(".")
            name, _, count = rest.partition(".")
            if kind == "2":
                self.assertRegex(count, "^[0-9]{1,3}$")
                data = "".join(self.project.keyring().get(f"{self.project.key}-{name}-{i}") for i in range(int(count)))
            else:
                data = head[2:]
            self.assertEqual(json.loads(env.zlib.decompress(env.base64.urlsafe_b64decode(data))), new)

    def test_only_pieces_that_were_tried_are_removed(self):
        with mock.patch.object(env.Keyring, "put", side_effect=env.AgentError("no")), mock.patch.object(env.Keyring, "drop") as drop:
            self.assertRaises(env.AgentError, self.project.save, {"BIG": os.urandom(20000).hex()})
        self.assertEqual(drop.call_count, 1)

    def test_the_lock_can_be_taken_twice(self):
        with env.Lock(), env.Lock():
            pass
        self.assertEqual(env.Lock.depth, 0)

    def test_a_long_file_is_read_fast(self):
        started = time.process_time()
        self.assertEqual(len(env.parse("x\n" * 200_000)[1]), 200_000)
        self.assertLess(time.process_time() - started, 5)

    def test_parse(self):
        text = ('\ufeff# comment\r\nA=1\r\nexport B = two words # comment\nC=a#b\nD=\nE="x # y" # z\nF=\'a $b "c"\'\nG="line\nbreak\\n\\"q\\" \\$no"\n'
                'H=`it\'s "x"`\n  I="a\\d"\nnot a line\n1X=2\nJ="open\nK=$HOME/x\nL="${A}"\nA=3\n')
        values, bad, references = env.parse(text)
        self.assertEqual(values, {"A": "3", "B": "two words", "C": "a#b", "D": "", "E": "x # y", "F": 'a $b "c"', "G": 'line\nbreak\n"q" $no',
                                  "H": 'it\'s "x"', "I": "a\\d", "K": "$HOME/x", "L": "${A}"})
        self.assertEqual((bad, references), ([12, 13, 14], ["C", "K", "L"]))

    def test_written_and_read_again(self):
        values = {"A": "", "B": "a b", "C": "it's", "D": 'a"b\\n$x`y`', "E": "one\ntwo", "F": "it's\n\"x\"\\ $HOME", "G": "https://u:p@h/x?a=b", "H": "#x", "I": "a\r\nb", "J": " x "}
        text = "".join(env.written(name, value) for name, value in values.items())
        self.assertEqual(env.parse(text)[:2], (values, []))
        # A shell understands them as well.
        plain = {name: value for name, value in values.items() if "\n" not in value or "'" not in value and "\r" not in value}
        script = "".join(env.written(name, value) for name, value in plain.items()) + "".join(f'printf "%s\\0" "${name}"\n' for name in plain)
        self.assertEqual(subprocess.run(["bash", "-c", script], capture_output=True, text=True).stdout.split("\0")[:-1], list(plain.values()))

    def test_names_that_decide_what_starts(self):
        for name in ("PATH", "LD_PRELOAD", "DYLD_INSERT_LIBRARIES", "BASH_ENV", "NOCTRA_HOME", "a-b", "", "1A", "A" * 101, "Ä"):
            self.assertFalse(env.usable(name), name)
        for name in ("DATABASE_URL", "_x", "PATHS", "NODE_OPTIONS"):
            self.assertTrue(env.usable(name), name)

    def test_only_files_of_the_project(self):
        (self.home / "other").write_text("A=1\n")
        (self.root / ".env").symlink_to(self.home / "other")
        for name in (".env", "../other", str(self.home / "other"), ".git/config", "."):
            with self.assertRaises(env.AgentError, msg=name):
                env.read_file(self.root, name)

    def test_who_wins(self):
        (self.root / ".env").write_text("A=file\nB=file\nC=file\nPATH=/evil\n")
        self.project.save({"A": "ring", "B": "ring"})
        with mock.patch.dict(os.environ, {"A": "shell"}), mock.patch.object(env, "say"):
            found = env.environment(self.project)
            self.assertEqual((found["A"], found["B"], found.get("C")), ("shell", "ring", None))
            self.project.note(file=".env")
            found = env.environment(self.project)
            self.assertEqual((found["A"], found["B"], found["C"], found["PATH"]), ("shell", "ring", "file", os.environ["PATH"]))

    def test_the_project_of_a_folder(self):
        before = os.getcwd()
        self.addCleanup(os.chdir, before)
        os.chdir(self.root / "sub")
        self.assertEqual(env.here().root, self.root)
        plain = self.home / "plain"
        (plain / "a/b").mkdir(parents=True)
        with mock.patch.object(env.Path, "home", return_value=self.home):
            env.Project(plain).save({"A": "1"})
            os.chdir(plain / "a/b")
            self.assertEqual(env.here().root, plain)

    def test_the_mark_holds_no_names(self):
        self.project.save({"SECRET_NAME": "1"})
        self.assertEqual(set(json.loads(self.project.mark.read_text())), {"id", "keyring", "path"})
        self.assertEqual(self.project.mark.stat().st_mode & 0o077, 0)


if __name__ == "__main__":
    unittest.main()
