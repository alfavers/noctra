"""Rules for the files of a project, and the sandbox of the auto mode.

A command in the sandbox works on an overlay: it sees the project, but its changes land in a folder of their own. Afterwards
they are taken over one by one, through the same rules as the file tools of the agent. So nothing a command writes is live
before it was checked, and nothing of the project ever has to be cleaned up.
"""
import fcntl
import fnmatch
import hashlib
import os
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import time
from pathlib import Path

SECRET_FILES = (
    ".env", ".env.*", "*.env", ".envrc", "*.pem", "*.key", "*.p12", "*.pfx", "*.jks", "*.keystore", "*.kdbx", "id_rsa*",
    "id_ed25519*", "id_ecdsa*", "id_dsa*", ".htpasswd", ".dockerconfigjson", "secret.*", "secrets", ".netrc", ".npmrc", ".pypirc", ".git-credentials", "credentials", "credentials.*",
    "*.tfstate", "*.tfvars", "secrets.*",
)
HARMLESS_FILES = (".env.example", ".env.sample", ".env.template", "*.pub")
# mise runs programs from its configuration at the next prompt, once the user trusted the file.
MISE_FILES = ("mise.toml", "mise.*.toml", ".mise*", "mise", ".tool-versions", ".rtx*")
# Everything else, tokens above all, stays outside of the sandbox.
BOX_ENV = re.compile(r"PATH|HOME|USER|LOGNAME|SHELL|LANG|LANGUAGE|LC_[A-Z]+|TZ|TERM|COLORTERM|NO_COLOR|CI|NODE_ENV"
                     r"|JAVA_HOME|GOPATH|GOROOT|RUSTUP_HOME|CARGO_HOME|VIRTUAL_ENV")
BOX_ETC = ("alternatives", "ssl", "pki", "ca-certificates", "crypto-policies", "ld.so.cache", "ld.so.conf", "ld.so.conf.d",
           "passwd", "group", "nsswitch.conf", "localtime", "java", "mime.types", "fonts")
# Languages and downloaded packages, but not the files with their passwords.
BOX_HOME = (".local/share/mise", ".local/bin", ".rustup", ".cargo/bin", ".cargo/registry", "go/pkg/mod", ".m2/repository")
MAX_MASKS = 2000
# Git settings whose value is a program or a file with more settings.
GIT_LIVE = re.compile(r"core\.(hookspath|fsmonitor|pager|editor|sshcommand|attributesfile|askpass)|include(if\..*)?\.path|sequence\.editor"
                      r"|(filter|diff|merge|credential|alias|pager|gpg|remote|uploadpack|difftool|mergetool)\..*", re.S)
# Files in the home folder that every shell reads.
SHELL_FILES = (".zshrc", ".zshenv", ".zprofile", ".zlogin", ".bashrc", ".bash_profile", ".bash_aliases", ".profile")


def is_secret(path):
    names = [part.lower() for part in Path(path).parts]
    return any(fnmatch.fnmatch(n, p) for n in names for p in SECRET_FILES) and not any(
        fnmatch.fnmatch(names[-1], p) for p in HARMLESS_FILES)


def inside(path, folder):
    return path == folder or folder in path.parents


def outside_path(root):
    """PATH without folders of the project: programs there belong to the repository, not to the user."""
    return os.pathsep.join(entry for entry in os.environ.get("PATH", "").split(os.pathsep)
                           if os.path.isabs(entry) and not inside(Path(entry).resolve(), root))


class Rules:
    """Which files of a project run programs merely because a prompt, a new shell or Git looks at the folder.

    None stands for "all of them": where a script can load others, only a question for every file is safe.
    """

    def __init__(self, root, path=""):
        self.root, self.known = root, {}
        self.always = self._outside(path)

    def _outside(self, path):
        """What the user's own files use from the project: folders of PATH, or None if their configuration lives there."""
        home = Path.home().resolve()
        configs = {(home / ".config").resolve(), Path(os.environ.get("XDG_CONFIG_HOME") or home / ".config").resolve()}
        # The checkout of Noctra that is running right now, or a folder of the user's configuration.
        if inside(Path(__file__).resolve(), self.root) or any(inside(self.root, folder) for folder in configs):
            return None
        for folder in (home, *configs):
            for link in self._links(folder, "." if folder == home else "", deep=folder != home):
                if inside(link, self.root):
                    return None
        folders = [home, *configs, Path(os.environ.get("ZDOTDIR") or home)]
        files = [folder / name for folder in folders for name in SHELL_FILES]
        files += [folder / "noctra" / name for folder in configs for name in ("local.zsh", "nvim.lua")]
        if any(self._mentioned(file, home) for file in files):
            return None
        found = {Path(entry).resolve() for entry in path.split(os.pathsep) if os.path.isabs(entry)}
        found.update(self._links(home / ".local/bin", "", deep=False))
        return {each for each in found if inside(each, self.root)} - {self.root}

    @staticmethod
    def _links(folder, start, deep):
        """Targets of the links in a folder."""
        try:
            entries = [entry for entry in folder.iterdir() if entry.name.startswith(start)]
        except OSError:
            return
        for entry in entries:
            try:
                if entry.is_symlink():
                    yield entry.resolve()
                elif deep and entry.is_dir():
                    yield from (each.resolve() for each in entry.iterdir() if each.is_symlink())
            except (OSError, RuntimeError):
                continue

    def _mentioned(self, file, home):
        """True if a shell file names the project. What it loads from there can load anything else."""
        try:
            text = file.read_text("utf-8", "replace") if file.is_file() else ""
        except OSError:
            return False
        for word in re.split(r"""[\s"'`;()=:,|&<>]+""", text):
            word = re.sub(r"^(\$HOME|\$\{HOME\}|~)(?=/)", lambda _: str(home), word)
            if "/" in word and "\0" not in word:
                path = Path(os.path.normpath(home / word))
                try:
                    if inside(path, self.root) or inside(path.resolve(), self.root):
                        return True
                except (OSError, RuntimeError):
                    continue
        return False

    def _paths(self, file, folder):
        """Words of a file that name something in the project."""
        try:
            text = file.read_text("utf-8", "replace") if file.is_file() else ""
        except OSError:
            return
        for word in re.split(r"""[\s"'`;(){}\[\]=,|&<>]+""", text.replace("{{config_root}}/", "").replace("{{ config_root }}/", "")):
            word = re.sub(r"^(\$HOME|\$\{HOME\}|~)(?=/)", lambda _: str(Path.home()), re.sub(r"^\$\{?PWD\}?/", "", word))
            if not word or "\0" in word:
                continue
            path = Path(os.path.normpath(folder / word))
            try:
                if path != self.root and path != folder and inside(path, self.root) and ("/" in word or path.is_file()):
                    yield path
            except OSError:
                continue

    def _git(self, folder):
        """Paths that the Git configuration of a repository names, None if a program of the project watches it."""
        found = set()
        try:
            entries = subprocess.run(["git", "config", "--null", "--list"], cwd=folder, capture_output=True, timeout=10,
                                     text=True, errors="replace").stdout.split("\0")
        except (OSError, subprocess.SubprocessError):
            return None
        for entry in entries:
            key, _, value = entry.partition("\n")
            if not GIT_LIVE.fullmatch(key) or key.endswith((".url", ".fetch", ".pushurl")):
                continue
            hooks, whole = key == "core.hookspath", key.startswith(("core.hooks", "include"))
            for word in [value] if whole else [value, *re.split(r"""[\s"'!;()]+""", value)]:
                word = os.path.expanduser(word)
                if not word or "\0" in word:
                    continue
                for base in (folder, folder / ".git"):
                    path = Path(os.path.normpath(base / word))
                    if not inside(path, self.root) or path == folder / ".git" or not (whole or "/" in word or path.is_file()):
                        continue
                    if key == "core.fsmonitor" or path == self.root:
                        return None
                    # Hook managers keep the scripts beside their own folder.
                    found.update({path, path.resolve(), *([path.parent] if hooks and path.parent != folder else [])})
        return found

    def _environment(self, folder):
        """Files that mise and direnv load at the prompt, None if they run scripts there."""
        found = set()
        files = [entry for entry in folder.iterdir() if any(fnmatch.fnmatch(entry.name, p) for p in MISE_FILES)]
        files += [folder / ".config" / "mise", *(folder / ".config").glob("mise*.toml")]
        for file in files:
            for part in [file] if file.is_file() else file.rglob("*.toml") if file.is_dir() else ():
                if re.search(r"exec\s*\(|source|hooks", part.read_text("utf-8", "replace")):
                    return None
                found.update(self._paths(part, folder))
        envrc = folder / ".envrc"
        if envrc.is_file() and shutil.which("direnv"):
            for line in envrc.read_text("utf-8", "replace").splitlines():
                if not re.fullmatch(r"\s*(#.*|(export\s+)?\w+=[^`$]*|dotenv(_if_exists)?(\s.*)?|PATH_add\s+[^`$;&|]*)?", line):
                    return None
            found.update(self._paths(envrc, folder))
        return found

    def _guarded(self, folder):
        if not folder.is_dir():
            return set()
        try:
            # A folder with HEAD, objects and refs is a Git repository, whatever its name.
            if os.path.lexists(folder / "HEAD"):
                return None
            found = self._environment(folder)
            if found is None:
                return None
            if (folder / "pyvenv.cfg").exists():
                found |= {folder / "bin", folder / "Scripts"}
            if (folder / ".git").exists():
                git = self._git(folder)
                return None if git is None else found | git
            return found
        except OSError:
            return None

    def live(self, path):
        """True if a change of this file needs a question even in auto mode."""
        if self.always is None:
            return True
        relative = path.relative_to(self.root)
        names = [part.lower() for part in relative.parts]
        if any(fnmatch.fnmatch(name, pattern) for name in names for pattern in MISE_FILES):
            return True
        if ".git" in names or "HEAD" in (relative.parts if sys.platform != "darwin" else [name.upper() for name in names]):
            return True
        if any(pair == ("node_modules", ".bin") for pair in zip(names, names[1:])) or names[-1] == "pyvenv.cfg":
            return True
        guarded = set(self.always)
        for folder in (self.root, *(self.root / parent for parent in relative.parents)):
            if folder not in self.known:
                self.known[folder] = self._guarded(folder)
            if self.known[folder] is None:
                return True
            guarded |= self.known[folder]
        return any(inside(path, folder) for folder in guarded)


class Unsafe(Exception):
    """The sandbox is not possible here. The text says why, if the user can change it."""


def _failed(error):
    raise error


def masks(root):
    """Files and folders that a command must not see: secrets, and sockets or pipes to programs outside.
    Returns them and the Git folders of the project."""
    found, repositories = set(), []

    def scan(folder):
        with os.scandir(folder) as entries:
            for entry in entries:
                path = Path(entry.path)
                link, directory = entry.is_symlink(), entry.is_dir(follow_symlinks=False)
                if is_secret(Path(entry.name)):
                    target = path.resolve()
                    # Behind another name the target would still be readable.
                    if target.exists() and target != root and inside(target, root):
                        found.add(target)
                elif not link and not directory and not entry.is_file(follow_symlinks=False):
                    found.add(path)
                if directory and entry.name == ".git":
                    repositories.append(path)
                elif directory and path not in found:
                    todo.append(path)
    todo = [root]
    while todo:
        folder = todo.pop()
        try:
            scan(folder)
        except PermissionError:
            raise Unsafe(f"{folder.relative_to(root)}: permission denied") from None
    if len(found) > MAX_MASKS:
        raise Unsafe("too many files with secrets")
    return {path for path in found if not any(parent in found for parent in path.parents)}, repositories


def git_configs(repository):
    """All configuration files of a Git folder, also those of submodules and worktrees."""
    for folder, folders, files in os.walk(repository, onerror=_failed):
        here = Path(folder)
        if here == repository:
            folders[:] = [name for name in folders if name in ("modules", "worktrees")]
        folders[:] = [name for name in folders if name not in ("objects", "refs", "logs", "hooks")]
        yield from (here / name for name in files if name in ("config", "config.worktree"))


def clean_git_config(text):
    """Without passwords in addresses and headers."""
    text = re.sub(r"\\\r?\n", "", text)
    text = re.sub(r"(://)[^/\s@]+@", r"\1", text)
    return "".join(line for line in text.splitlines(True) if not re.search(r"(?i)extraheader|password|token|secret|authorization", line))


class Box:
    """One command in the sandbox. Use as a context manager; `prefix` starts it, `changes` lists what it did."""

    def __init__(self, root):
        self.root, self.folder, self.prefix, self.lock = root, None, None, None

    def __enter__(self):
        """Raises Unsafe where the sandbox is not possible."""
        home = Path.home().resolve()
        bwrap = shutil.which("bwrap", path=outside_path(self.root))
        # From WSL programs reach Windows, and whether the sandbox closes every such way has not been tested there.
        if not bwrap or inside(home, self.root) or os.environ.get("WSL_DISTRO_NAME"):
            raise Unsafe
        cache = Path(os.environ.get("XDG_CACHE_HOME") or home / ".cache").resolve() / "noctra"
        if inside(cache, self.root):
            raise Unsafe
        try:
            cache.mkdir(parents=True, exist_ok=True)
            self._sweep(cache)
            self.folder = Path(tempfile.mkdtemp(prefix="box-", dir=cache))
            # Held until the end of this process, so that others can tell a box in use from a left one.
            self.lock = open(self.folder / "lock", "w")
            fcntl.flock(self.lock, fcntl.LOCK_EX)
            self.start = os.fstat(self.lock.fileno()).st_ctime_ns
            self.prefix = self._arguments(bwrap, home)
            if subprocess.run([*self.prefix, "true"], capture_output=True, timeout=30).returncode != 0:
                raise Unsafe
        except (OSError, ValueError, subprocess.SubprocessError, Unsafe) as error:
            self.__exit__()
            raise Unsafe(str(error) if isinstance(error, Unsafe) else "") from error
        except BaseException:
            self.__exit__()
            raise
        return self

    def __exit__(self, *_):
        if self.folder:
            self._delete(self.folder)
            self.lock.close()

    @staticmethod
    def _delete(folder):
        for here, folders, _ in os.walk(folder):
            for name in folders:
                path = os.path.join(here, name)
                try:
                    if not os.path.islink(path):
                        os.chmod(path, 0o700)
                except OSError:
                    continue
        shutil.rmtree(folder, ignore_errors=True)

    def _sweep(self, cache):
        """Deletes what a killed agent left."""
        for folder in cache.glob("box-*"):
            try:
                with open(folder / "lock") as lock:
                    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    self._delete(folder)
            except FileNotFoundError:
                if time.time() - folder.stat().st_mtime > 3600:
                    self._delete(folder)
            except OSError:
                continue

    def _arguments(self, bwrap, home):
        self.upper = self.folder / "upper"
        work, empty = self.folder / "work", self.folder / "empty"
        self.upper.mkdir()
        work.mkdir()
        empty.touch()
        args = [bwrap, "--unshare-all", "--die-with-parent", "--new-session", "--proc", "/proc", "--dev", "/dev"]
        # Only what programs need to run. Data of other programs and their sockets stay invisible.
        args += ["--ro-bind", "/usr", "/usr"]
        for name in ("bin", "sbin", "lib", "lib32", "lib64"):
            path = Path("/") / name
            if path.is_symlink():
                args += ["--symlink", os.readlink(path), str(path)]
            elif path.is_dir():
                args += ["--ro-bind", str(path), str(path)]
        for name in BOX_ETC:
            args += ["--ro-bind-try", f"/etc/{name}", f"/etc/{name}"]
        args += ["--tmpfs", "/tmp", "--dir", "/var/tmp", "--tmpfs", str(home)]
        for name in BOX_HOME:
            if (home / name).is_dir():
                args += ["--ro-bind", str(home / name), str(home / name)]
        root = str(self.root)
        args += ["--overlay-src", root, "--overlay", str(self.upper), str(work), root]
        hidden, repositories = masks(self.root)
        number = 0
        for config in (each for repository in repositories for each in git_configs(repository)):
            if config.is_symlink() or not config.is_file():
                continue
            number += 1
            clean = self.folder / f"config{number}"
            clean.write_text(clean_git_config(config.read_text("utf-8", "surrogateescape")), "utf-8", "surrogateescape")
            args += ["--ro-bind", str(clean), str(config)]
        for path in sorted(hidden):
            if path.is_dir():
                args += ["--tmpfs", str(path), "--remount-ro", str(path)]
            else:
                args += ["--ro-bind", str(empty), str(path)]
        return [*args, "--remount-ro", "/", "--chdir", root, "--"]

    def changes(self):
        """Returns (written, deleted, made, gone, refused) relative to the project: files, files, folders, folders, anything."""
        written, deleted, made, gone, refused = [], [], [], [], []

        def vanished(relative):
            """Everything below a deleted path, one by one."""
            path = self.root / relative
            if path.is_dir() and not path.is_symlink():
                for folder, folders, files in os.walk(path, onerror=_failed):
                    here = Path(folder).relative_to(self.root)
                    gone.append(here)
                    if ".git" in (*folders, *files):
                        refused.append(here / ".git")
                    deleted.extend(here / name for name in (*files, *(n for n in folders if (Path(folder) / n).is_symlink())))
            elif os.path.lexists(path):
                deleted.append(relative)

        # The kernel marks only the uppermost folder that was replaced, so its mark holds for all below it.
        todo = [(Path(), False)]
        while todo:
            relative, replaced = todo.pop()
            upper, lower = self.upper / relative, self.root / relative
            try:
                entries = sorted(os.scandir(upper), key=lambda entry: entry.name)
            except OSError:
                refused.append(relative)
                continue
            try:
                replaced = replaced or os.getxattr(upper, "user.overlay.opaque") == b"y"
            except OSError:
                pass
            if replaced and lower.is_dir():
                names = {entry.name for entry in entries}
                for name in sorted(set(os.listdir(lower)) - names):
                    vanished(relative / name)
            for entry in entries:
                path, info = relative / entry.name, entry.stat(follow_symlinks=False)
                target = self.root / path
                if entry.name.lower() == ".git":
                    refused.append(path)
                elif stat.S_ISCHR(info.st_mode) and info.st_rdev == 0:
                    vanished(path)
                elif stat.S_ISDIR(info.st_mode):
                    if target.is_symlink() or (target.exists() and not target.is_dir()):
                        refused.append(path)
                    else:
                        if not target.exists():
                            made.append(path)
                        todo.append((path, replaced))
                elif stat.S_ISREG(info.st_mode) and not target.is_symlink() and not target.is_dir():
                    written.append(path)
                else:
                    refused.append(path)
        return written, deleted, made, gone, refused

    def touched(self, path):
        """True if somebody else changed this file of the project while the command ran."""
        try:
            info = os.lstat(self.root / path)
        except OSError:
            return False
        return max(info.st_mtime_ns, info.st_ctime_ns) > self.start


def digest(path):
    """Fingerprint of a regular file, None without one."""
    if path.is_symlink() or not path.is_file():
        return None
    result = hashlib.sha256()
    with open(path, "rb") as file:
        for block in iter(lambda: file.read(1 << 20), b""):
            result.update(block)
    return result.digest()
