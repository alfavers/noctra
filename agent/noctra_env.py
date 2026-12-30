"""Variables of a project: secrets from the keyring of the system, and on request a .env file. Python 3.9+.

Rules:
- A value never stands in a command line, in a message or in a file of Noctra. Only `show` and `export` give it out.
- A project is its folder. Git is not asked: a foreign repository could claim to belong to another one.
- What the shell already has wins, then the keyring, then the file.
"""
import base64
import errno
import fcntl
import getpass
import hashlib
import json
import os
import platform
import re
import secrets
import shutil
import signal
import subprocess
import sys
import zlib
from pathlib import Path

import noctra_agent as agent
from noctra_agent import AgentError, WindowsKeys, paint, say, single_line, t

SERVICE = "noctra-env"
CHUNK = 2500  # `security` on a Mac cuts its input off at 4096 characters, secret-tool at 8192.
MOST = 100_000
NAME = re.compile(r"[A-Za-z_][A-Za-z0-9_]{0,99}")
# These decide which programs start, or belong to the system and to Noctra.
RESERVED = re.compile(r"PATH|HOME|SHELL|USER|IFS|ENV|BASH_ENV|SHELLOPTS|BASHOPTS|ZDOTDIR|LD_.*|DYLD_.*|NOCTRA_.*")


def folder():
    return Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "noctra" / "env"


def key_of(root):
    return hashlib.sha256(str(root).encode("utf-8", "surrogateescape")).hexdigest()[:24]


def usable(name):
    return bool(NAME.fullmatch(name)) and not RESERVED.fullmatch(name)


# ── Keyring ──────────────────────────────────────────────────────────
class NoKeyring(AgentError):
    """This computer keeps no keyring at all, for example a server."""


class Keyring:
    """Small pieces of text under a name. The programs get them through stdin, so no process list shows them."""

    def __init__(self, label):
        self.label = f"Noctra env {label}"
        self.kind = "windows" if WindowsKeys.program() else "mac" if platform.system() == "Darwin" else "linux"
        self.program = {"windows": "", "mac": "security", "linux": "secret-tool"}[self.kind]
        if self.program and not shutil.which(self.program):
            raise NoKeyring(t("env_no_keyring"))

    def run(self, *arguments, text=None):
        try:
            return subprocess.run([self.program, *arguments], input=text, stdin=subprocess.DEVNULL if text is None else None,
                                  capture_output=True, text=True, errors="replace", timeout=300)
        except (OSError, subprocess.SubprocessError):
            raise AgentError(t("env_locked", self.program)) from None

    def get(self, name):
        """The text, or None if there is none. A locked keyring is an error: otherwise the next save would lose what is in it."""
        if self.kind == "windows":
            file = WindowsKeys.file(f"env-{name}")
            if not file.exists():
                return None
            text = WindowsKeys.load(f"env-{name}")
            if not text:
                raise AgentError(t("env_locked", "Windows"))
            return text
        if self.kind == "mac":
            result = self.run("find-generic-password", "-s", SERVICE, "-a", name, "-w")
            missing = result.returncode == 44
        else:
            result = self.run("lookup", "service", SERVICE, "account", name)
            missing = result.returncode != 0 and not result.stderr.strip()
        if result.returncode == 0:
            return result.stdout.strip()
        if missing:
            return None
        if re.search(r"\.service files|ServiceUnknown|autolaunch|transport|[Cc]ould not connect", result.stderr):
            # The program is there, but nothing that keeps a keyring, for example on a server.
            raise NoKeyring(t("env_no_keyring"))
        raise AgentError(t("env_locked", single_line(result.stderr.strip() or self.program)))

    def put(self, name, text):
        if self.kind == "windows":
            hidden = WindowsKeys.run(WindowsKeys.ENCRYPT, text)
            if hidden:
                agent.write_private(WindowsKeys.file(f"env-{name}"), hidden + "\n")
        elif self.kind == "mac":
            self.run("-i", text=f'add-generic-password -U -s "{SERVICE}" -a "{name}" -l "{self.label}" -w "{text}"\n')
        else:
            self.run("store", "--label", self.label, "service", SERVICE, "account", name, text=text)
        # Not every program tells that it failed.
        if self.get(name) != text:
            raise AgentError(t("env_not_saved"))

    def drop(self, name):
        if self.kind == "windows":
            WindowsKeys.file(f"env-{name}").unlink(missing_ok=True)
        elif self.kind == "mac":
            self.run("delete-generic-password", "-s", SERVICE, "-a", name)
        else:
            self.run("clear", "service", SERVICE, "account", name)


class Broken(AgentError):
    """There is an entry, but nobody can read it."""


class Missing(Broken):
    """There should be an entry. A locked keyring of GNOME says only that it found nothing."""


class Project:
    def __init__(self, root):
        self.root, self.key = Path(root), key_of(root)
        self.mark = folder() / f"{self.key}.json"
        self.ring, self.fresh = None, []
        self.careful = False  # True after check(): then load() asks as well if the note is gone.

    # The entry of a project is "1.<data>", or "2.<name>.<count>" if the data is in several pieces. Since 1.26.0 the mark
    # of the folder follows after the data or after the 8 signs of the name, where 1.25.0 does not mind it. So an entry
    # without a note still shows where it belongs.
    def keyring(self):
        if not self.ring:
            self.ring = Keyring(re.sub(r"[^A-Za-z0-9._-]", "_", self.root.name)[:40])
        return self.ring

    def pieces(self, head):
        kind, _, rest = (head or "").partition(".")
        name, _, count = rest.partition(".")
        return [f"{self.key}-{name}-{number}" for number in range(int(count))] if kind == "2" and re.fullmatch(r"[0-9]{1,3}", count) else []

    @staticmethod
    def owner(head):
        """The mark that was saved with the entry, or nothing in an entry of 1.25.0."""
        kind, one, two = [*(head or "").split("."), "", ""][:3]
        return two if kind == "1" else one[8:]

    def load(self):
        head = self.keyring().get(self.key)
        while True:
            try:
                values = self.read(head)
                if values and self.careful and not self.mark.exists():
                    # Without the note only a mark inside of .git shows that these variables belong to this folder.
                    mine, saved = self.identity(), self.owner(head)
                    if mine in ("", "git:", self.inode()) or (saved and mine != f"git:{saved}"):
                        self.ask()
                        with Lock():
                            self.note(keyring=True)
                return values
            except Broken:
                # Another window may have saved in between: then the old pieces are gone and there is a new entry.
                now = self.keyring().get(self.key)
                if now == head:
                    raise
                head = now

    def load_to_change(self):
        """Whoever finds nothing where nothing is expected may only have a locked keyring. Saving a trial unlocks it."""
        values = self.load()
        if not values and not self.about().get("keyring"):
            try:
                self.keyring().put(f"{self.key}-trial", "1")
            finally:
                self.keyring().drop(f"{self.key}-trial")
            values = self.load()
        return values

    def read(self, head):
        if head is None:
            if self.about().get("keyring"):
                raise Missing(t("env_missing"))
            return {}
        try:
            data = head.split(".")[1] if head.startswith("1.") else "".join(self.keyring().get(name) or "" for name in self.pieces(head))
            values = json.loads(zlib.decompress(base64.urlsafe_b64decode(data)))
            return {str(name): str(value) for name, value in values.items()}
        except (ValueError, zlib.error, AttributeError, IndexError):
            raise Broken(t("env_broken")) from None

    def save(self, values):
        """First the new pieces, then the entry, then the old pieces go: a stop in between loses nothing."""
        if len(json.dumps(values)) > MOST:
            raise AgentError(t("env_big", f"{MOST // 1000}"))
        ring = self.keyring()
        before, self.fresh = ring.get(self.key), []
        old = self.pieces(before)
        if values:
            # The note comes first: an entry without a note would be left out silently.
            self.note(keyring=True)
        try:
            self.write(values, ring)
        except AgentError:
            # Only if really nothing is there. After an interruption the note stays: rather one question too many.
            if before is None and ring.get(self.key) is None:
                self.note(keyring=False)
            raise
        except (KeyboardInterrupt, SystemExit):
            # Either the new entry is there, then the old pieces go, or the old one still is, then the new ones do.
            now = ring.get(self.key)
            if now:
                self.sweep(ring, self.fresh if now == before else old)
            raise
        self.sweep(ring, old)
        self.note(keyring=bool(values))

    @staticmethod
    def sweep(ring, names):
        """Removes pieces that nothing points to. Nobody would find them later, so an interruption waits until they are gone."""
        late = None
        for name in names:
            try:
                ring.drop(name)
            except (KeyboardInterrupt, SystemExit) as stopped:
                late = stopped
                ring.drop(name)
        if late:
            raise late

    def write(self, values, ring):
        if values:
            text = json.dumps(values)
            data = base64.urlsafe_b64encode(zlib.compress(text.encode())).decode()
            kind, _, mine = self.identity().partition(":")
            mark = mine if kind == "git" and re.fullmatch(r"[0-9a-f]+", mine) else ""
            head = "1." + data + (f".{mark}" if mark else "")
            if len(data) > CHUNK:
                parts = [data[i:i + CHUNK] for i in range(0, len(data), CHUNK)]
                head = f"2.{secrets.token_hex(4)}{mark}.{len(parts)}"
                tried = self.fresh
                try:
                    for name, part in zip(self.pieces(head), parts):
                        tried.append(name)
                        ring.put(name, part)
                except BaseException:
                    self.sweep(ring, tried)
                    raise
            ring.put(self.key, head)
        else:
            # The pieces go first: whoever deletes and is interrupted can still find the rest and delete again.
            for name in self.pieces(ring.get(self.key)):
                ring.drop(name)
            ring.drop(self.key)
            if ring.get(self.key) is not None:
                raise AgentError(t("env_not_saved"))

    # What stands outside of the keyring: the folder, whether there is something in the keyring, and the file to load.
    def about(self):
        try:
            data = json.loads(self.mark.read_text("utf-8"))
            if isinstance(data, dict):
                return data
        except FileNotFoundError:
            return {}
        except (OSError, ValueError):
            pass
        return {"keyring": True}  # A damaged note: rather ask in vain than leave something out.

    def note(self, **changes):
        data = {**self.about(), **changes, "path": os.fsencode(self.root).decode("utf-8", "replace")}
        if data.get("keyring") or data.get("file"):
            data["id"] = self.identity(make=True)
            # lib/project_env.sh looks for the path in this text.
            agent.write_private(self.mark, json.dumps(data, ensure_ascii=False) + "\n")
        else:
            self.mark.unlink(missing_ok=True)

    def identity(self, make=False):
        """Tells this folder from another one that comes to the same place later. No clone can bring a file inside of .git."""
        git = self.root / ".git"
        if git.is_dir() and not git.is_symlink():
            file = git / "noctra-project"
            try:
                if make and not os.path.lexists(file):
                    agent.write_private(file, secrets.token_hex(8) + "\n")
                text = file.read_text("ascii").strip()[:40]
                if text or not make:
                    return "git:" + text
            except (OSError, ValueError):
                if not make:
                    return "git:"
        return self.inode()

    def inode(self):
        try:
            return f"folder:{self.root.stat().st_ino}"
        except OSError:
            return ""

    def check(self):
        """Asks before a different folder at the same place gets what was saved for the earlier one."""
        self.careful = True
        # Saved before `git init`, or .git cannot be written: then the folder itself was noted.
        if self.mark.exists() and self.about().get("id") not in (self.identity(), self.inode()):
            self.ask()
            with Lock():
                self.note()
        return self

    def ask(self):
        """NOCTRA_YES is no answer here: it would hand the secrets to whatever lies in this place."""
        if not sys.stdin.isatty():
            raise AgentError(t("env_other"))
        warn(t("env_other"))
        if not confirm(t("env_other_ask", single_line(self.root)), always=True):
            raise AgentError(t("env_other_no"))

    def file(self):
        """The .env file that `noctra run` loads, only if the user asked for that in this project."""
        name = self.about().get("file")
        return name if isinstance(name, str) else ""


class Lock:
    """Two windows that save at the same time must not lose what the other one saved."""

    depth, handle = 0, None  # Of this process: whoever has the lock may take it again.

    def __enter__(self):
        if not Lock.depth:
            folder().mkdir(parents=True, exist_ok=True, mode=0o700)
            handle = open(folder() / ".lock", "w")
            try:
                fcntl.flock(handle, fcntl.LOCK_EX)
            except BaseException:
                handle.close()
                raise
            Lock.handle = handle
        Lock.depth += 1

    def __exit__(self, *_):
        Lock.depth -= 1
        if not Lock.depth:
            Lock.handle.close()


# ── .env files ───────────────────────────────────────────────────────
def parse(text):
    """Returns (values, lines that are none, names with a value that not every program reads in the same way)."""
    values, bad, references = {}, [], []
    number = counted = 0
    text = text.lstrip("\ufeff").replace("\r\n", "\n")
    place = 0
    while place < len(text):
        end = text.find("\n", place)
        end = len(text) if end < 0 else end
        line = text[place:end]
        if not line.strip() or line.lstrip().startswith("#"):
            place = end + 1
            continue
        number, counted = number + text.count("\n", counted, place), place
        start = re.match(r"[ \t]*(?:export[ \t]+)?([A-Za-z_][A-Za-z0-9_]*)[ \t]*=[ \t]*", line)
        if not start:
            bad.append(number + 1)
            place = end + 1
            continue
        name, at = start[1], place + start.end()
        quoted = re.compile(r"""'([^']*)'|"((?:\\.|[^"\\])*)"|`([^`]*)`""", re.S).match(text, at)
        if text[at:at + 1] in ("'", '"', "`"):
            rest = re.compile(r"[ \t]*(?:#[^\n]*)?(?:\n|$)").match(text, quoted.end()) if quoted else None
            if not rest:
                bad.append(number + 1)
                place = end + 1
                continue
            value = next(part for part in quoted.groups() if part is not None)
            open_to_all = quoted[2] is not None and re.search(r"(?<!\\)\$[A-Za-z_{(]", value)
            if quoted[2] is not None:
                value = re.sub(r"\\(.)", lambda m: {"n": "\n", "r": "\r", "t": "\t"}.get(m[1], m[1] if m[1] in '"\\$`' else m[0]), value, flags=re.S)
            place = rest.end()
        else:
            value = re.split(r"(?:^|[ \t])#", text[at:end], maxsplit=1)[0].strip()
            open_to_all = re.search(r"""\$[A-Za-z_{(]|[#"'`\\]""", value)
            place = end + 1
        if "\0" in value:
            bad.append(number + 1)
            continue
        values[name] = value
        references = [one for one in references if one != name] + ([name] if open_to_all else [])
    return values, bad, references


def written(name, value):
    """A line that the usual programs read back as the same value."""
    if re.fullmatch(r"[A-Za-z0-9_.:/@%+=,-]*", value):
        return f"{name}={value}\n"
    if "'" not in value and "\r" not in value:
        return f"{name}='{value}'\n"
    for old, new in (("\\", "\\\\"), ('"', '\\"'), ("$", "\\$"), ("`", "\\`"), ("\n", "\\n"), ("\r", "\\r")):
        value = value.replace(old, new)
    return f'{name}="{value}"\n'


def place_of(root, name):
    """A file directly in the project or below it, never through a link that leads out."""
    path = root / name
    real = path.resolve()
    if root not in real.parents or ".git" in real.relative_to(root).parts or name != single_line(name, 300):
        raise AgentError(t("env_outside", single_line(name)))
    return path


def read_file(root, name, quiet=False):
    path = place_of(root, name)
    if not path.is_file():
        raise AgentError(t("env_file_missing", single_line(name)))
    if path.stat().st_size > 1_000_000:
        raise AgentError(t("env_big", "1000"))
    try:
        values, bad, references = parse(path.read_text("utf-8"))
    except (OSError, ValueError):
        raise AgentError(t("env_file_missing", single_line(name))) from None
    left = [one for one in values if not usable(one)]
    if not quiet:
        if bad:
            warn(t("env_lines", single_line(name), ", ".join(map(str, bad[:20]))))
        if left:
            warn(t("env_name", ", ".join(left[:20])))
        if references:
            warn(t("env_refs", ", ".join(references[:20])))
    return {one: value for one, value in values.items() if usable(one)}


def git_sees(root, name):
    """True if a commit could take the file along."""
    if not (root / ".git").exists() or not shutil.which("git"):
        return False
    env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
    result = subprocess.run(["git", "-C", str(root), "-c", "core.fsmonitor=false", "check-ignore", "-q", "--", name], env=env, capture_output=True)
    return result.returncode == 1


# ── Commands ─────────────────────────────────────────────────────────
def warn(text):
    say("  " + paint("33", "! ") + text)


def done(text):
    say("  " + paint("32", "✓ ") + text)


def confirm(question, always=False):
    if os.environ.get("NOCTRA_YES") == "1" and not always:
        return True
    if not sys.stdin.isatty():
        raise AgentError(t("ai_no_terminal"))
    try:
        sys.stderr.write(f"  {paint('35', '?')} {question} {t('yes_no_hint')} ")
        sys.stderr.flush()
        return sys.stdin.readline().strip().lower() in agent.YES
    except KeyboardInterrupt:
        say()
        return False


def merge(project, new):
    """Adds values. Whoever would lose one is asked first."""
    with Lock():
        values = project.load_to_change()
        changed = [name for name in new if name in values and values[name] != new[name]]
        if changed and not confirm(t("env_replace", ", ".join(changed[:20]))):
            return False
        project.save({**values, **new})
    return True


def show(project):
    root, about = project.root, project.about()
    name = project.file() or ".env"
    say(f"\n  {paint('1;35', single_line(root.name, 60))} {paint('2', single_line(root, 100))}\n")
    values, trouble = {}, None
    try:
        values = project.load()
    except AgentError as error:
        trouble = error
    if not trouble and bool(values) != bool(about.get("keyring")):
        with Lock():
            project.note(keyring=bool(values))
    from_file, there = {}, os.path.lexists(root / name)
    if there:
        try:
            from_file = read_file(root, name)
        except AgentError as error:
            warn(str(error))
    wide = max([len(one) for one in (*values, *from_file)] + [0])
    for one in sorted({*values, *from_file}):
        ring = one in values
        notes = [t("env_keyring") if ring else name]
        if ring and one in from_file:
            notes.append(t("env_both", name))
        if one in os.environ:
            notes.append(t("env_shell"))
        say(f"  {paint('32', '●') if ring else paint('2', '○')} {one.ljust(wide)}  {paint('2', ' · '.join(notes))}")
    if values or from_file:
        say()
    if trouble:
        # Without a keyring the file is the normal way and no error.
        say("  " + paint("33", str(trouble)))
    elif not values and not from_file:
        agent.hint(t("env_none"))
    if there:
        agent.hint(t("env_file_on" if project.file() else "env_file_off", name))
        if git_sees(root, name):
            warn(t("env_git", name))
    elif project.file():
        warn(t("env_file_missing", name))


def set_one(project, name):
    if "=" in name:
        raise AgentError(t("env_inline", single_line(name.partition("=")[0], 60)))
    if not usable(name):
        raise AgentError(t("env_name", single_line(name, 60)))
    project.keyring()  # Before the user types something that cannot be saved.
    if sys.stdin.isatty():
        say("  " + t("env_ask", name))
        value = getpass.getpass("  ")
    else:
        value = re.sub(r"\r?\n\Z", "", sys.stdin.read())
    if not value:
        raise AgentError(t("env_empty"))
    if "\0" in value:
        raise AgentError(t("env_not_saved"))
    with Lock():
        project.save({**project.load_to_change(), name: value})
    done(t("env_saved", name))


def export(project, name):
    path, values = place_of(project.root, name), project.load()
    if not values:
        raise AgentError(t("env_nothing"))
    if path.is_symlink() or path.exists() and not path.is_file():
        raise AgentError(t("env_outside", single_line(name)))
    if path.exists():
        lost = [one for one in read_file(project.root, name, quiet=True) if one not in values]
        if not confirm(t("env_exists_lost", name, ", ".join(lost[:20])) if lost else t("env_exists", name)):
            return 1
    agent.write_private(path, "".join(written(one, value) for one, value in values.items()))
    done(t("env_exported", name, len(values)))
    odd = [one for one, value in values.items() if "\r" in value or "'" in value and re.search(r'["$`\\\n]', value)]
    if odd:
        warn(t("env_odd", ", ".join(odd[:20])))
    if git_sees(project.root, name):
        warn(t("env_git", name))
    return 0


def environment(project, search=False):
    """The variables of this shell plus those of the project."""
    env, told = dict(os.environ), []
    about = project.about()
    sources = []
    if about.get("keyring") or search:
        try:
            sources.append((t("env_keyring"), project.load()))
        except NoKeyring:
            # Nothing is expected in it, so .env alone is fine.
            if about.get("keyring"):
                raise
    if project.file():
        sources.append((project.file(), read_file(project.root, project.file())))
    for label, values in sources:
        new = {name: value for name, value in values.items() if name not in env}
        env.update(new)
        if new:
            told.append(f"{label}: {len(new)}")
    if told:
        say(paint("2", "󰌆 " + " · ".join(told)))
    return env


def start(project, command, search=False):
    # What Python adds to a very plain environment is not for the program.
    if os.environ.pop("NOCTRA_LC_CTYPE", None) == "":
        os.environ.pop("LC_CTYPE", None)
    if os.environ.get("NOCTRA_ENV") == "0" or not project:
        env = dict(os.environ)
    else:
        try:
            env = environment(project.check(), search)
        except AgentError as error:
            # Half of the variables would be worse than a clear answer.
            say("  " + paint("31", "✗ ") + str(error))
            agent.hint(t("env_not_started"))
            return 1
    # Only meant for this program. NOCTRA_YES would answer questions of a noctra further down.
    env.pop("NOCTRA_YES", None)
    # Python ignores these signals, and the next program would inherit that.
    for one in (signal.SIGPIPE, signal.SIGXFSZ):
        signal.signal(one, signal.SIG_DFL)
    try:
        os.execvpe(command[0], command, env)
    except FileNotFoundError:
        say("  " + paint("31", "✗ ") + t("run_missing", single_line(command[0])))
        return 127
    except OSError as error:
        script = shutil.which(command[0], path=env.get("PATH"))
        if error.errno == errno.ENOEXEC and script:
            # A script without a first line that names its program. A shell runs it itself.
            os.execve("/bin/sh", ["sh", script, *command[1:]], env)
        say("  " + paint("31", "✗ ") + single_line(error))
        return 126


def here(path=None):
    """The project around this folder, or the one of a folder that may be gone."""
    if path is None:
        root = agent.project_root()
        if not (root / ".git").exists():
            # Without Git the folder counts in which the variables were saved, also from further inside.
            root = next((one for one in (root, *root.parents) if one != Path.home().resolve() and (folder() / f"{key_of(one)}.json").exists()), root)
        return Project(root)
    root = Path(path).expanduser()
    return Project(root.resolve())


def listing():
    found = False
    for file in sorted(folder().glob("*.json")):
        try:
            data = json.loads(file.read_text("utf-8"))
            path = str(data["path"])
        except (OSError, ValueError, KeyError, TypeError):
            continue
        found = True
        notes = [t("env_keyring")] * bool(data.get("keyring")) + [single_line(data.get("file"), 60)] * bool(data.get("file"))
        gone = "" if Path(path).is_dir() else "  " + paint("33", t("env_gone"))
        say(f"  {single_line(path, 200)}  {paint('2', ' · '.join(notes))}{gone}")
    if not found:
        agent.hint(t("env_none"))


def stop(number, _frame):
    raise SystemExit(128 + number)


def main(argv):
    # Ends a keyring program that still waits for a password as well. Python kills it when an exception passes.
    for one in (signal.SIGTERM, signal.SIGHUP):
        if signal.getsignal(one) == signal.SIG_DFL:
            signal.signal(one, stop)
    action, rest = (argv[0] if argv else ""), argv[1:]
    if action == "_start":  # From `noctra run`: the folder, then the command.
        try:
            project = here()
        except AgentError:
            project = None  # The home folder can have tasks, but is no project.
        return start(project, rest)
    if action == "run":
        rest = rest[1:] if rest[:1] == ["--"] else rest
        if rest:
            return start(here(), rest, search=True)
    if os.environ.get("NOCTRA_ENV") == "0":
        raise AgentError(t("env_off"))
    if action == "" and not rest:
        show(here().check())
    elif action == "list" and not rest:
        listing()
    elif action == "set" and len(rest) == 1:
        set_one(here().check(), rest[0])
    elif action == "show" and len(rest) == 1:
        values = here().check().load()
        if rest[0] not in values:
            raise AgentError(t("env_unknown", single_line(rest[0], 60)))
        print(values[rest[0]])
    elif action == "remove" and len(rest) == 1:
        project = here().check()
        with Lock():
            values = project.load()
            if values.pop(rest[0], None) is None:
                raise AgentError(t("env_unknown", single_line(rest[0], 60)))
            project.save(values)
        done(t("env_removed", rest[0]))
    elif action == "import" and len(rest) < 2:
        project, name = here().check(), rest[0] if rest else ".env"
        values = read_file(project.root, name)
        if not values:
            raise AgentError(t("env_nothing"))
        if not merge(project, values):
            return 1
        done(t("env_imported", len(values), name))
    elif action == "export" and len(rest) < 2:
        return export(here().check(), rest[0] if rest else ".env")
    elif action == "copy" and len(rest) == 1:
        project, other = here().check(), here(rest[0])
        values = other.load()
        if not values:
            raise AgentError(t("env_nothing"))
        if not merge(project, values):
            return 1
        done(t("env_copied", len(values), single_line(other.root)))
    elif action == "file" and len(rest) == 1:
        project = here().check()
        if rest[0] == "off":
            with Lock():
                project.note(file="")
            done(t("env_file_off", ".env"))
        else:
            name = ".env" if rest[0] == "on" else rest[0]
            read_file(project.root, name)
            with Lock():
                project.note(file=name)
            done(t("env_file_on", name))
    elif action == "clear" and len(rest) < 2:
        project = here(rest[0] if rest else None)
        with Lock():
            try:
                count = len(project.load())
            except Missing:
                # Locked, or deleted by hand. Only the note goes, so nothing is lost if it was locked.
                if not confirm(t("env_forget_ask")):
                    return 1
                project.note(keyring=False)
                done(t("env_forgotten"))
                return 0
            except Broken:
                count = "?"
            if not count:
                raise AgentError(t("env_nothing"))
            if not confirm(t("env_clear", count, single_line(project.root))):
                return 1
            project.save({})
        done(t("env_cleared"))
    else:
        say("  " + t("env_usage"))
        return 2
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except AgentError as failure:
        say("  " + paint("31", "✗ ") + str(failure))
        sys.exit(1)
    except KeyboardInterrupt:
        say()
        sys.exit(130)
