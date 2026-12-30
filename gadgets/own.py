"""Gadgets of the user: programs in ~/.config/noctra/gadgets. What such a program prints becomes a card.

The first line is also the short text for tmux and the greeting. A tab puts the rest of a line to the right.
  :green Text    a colour      :bar 70    a bar in percent      :graph 1 4 2 8    a curve
Comments at the top of the file say how it is shown:
  noctra-title, noctra-icon, noctra-every (30s, 5m, 1h), noctra-bar: on, noctra-greeting: on

Only programs that belong to the user and that nobody else can change are run. noctra sync leaves this folder out: it
must not bring programs to another computer.
"""
import contextlib
import grp
import os
import pwd
import re
import select
import signal
import stat
import subprocess
import time

import sensors
from sensors import clean

FOLDER = sensors.CONFIG / "gadgets"
NAME = re.compile(r"[a-z][a-z0-9_]{0,23}", re.A)
LINES, LETTERS, SECONDS = 12, 20_000, 20
TEMPLATE = """#!/bin/sh
# noctra-title: {title}
# noctra-icon: 󰐱
# noctra-every: 1m
# noctra-bar: off
# noctra-greeting: off

# The first line is also the short text for tmux and the greeting. A tab puts the rest of a line to the right.
printf ':green Hello\\t%s\\n' "$(date +%H:%M)"

# A bar in percent and a curve.
echo ':bar 70'
echo ':graph 1 3 2 5 4 8 6 9'
"""


def path(name):
    """The file of a gadget, with or without an ending. One that can be executed comes before its data."""
    if not NAME.fullmatch(name):
        return None
    try:
        files = sorted((file for file in FOLDER.iterdir() if file.name.partition(".")[0] == name and file.is_file()),
                       key=lambda file: (not os.access(file, os.X_OK), file.name))
    except OSError:
        return None
    return files[0] if files else None


def _owners():
    """Whose files may run: mine and those of root."""
    return {0, os.getuid()}


def _folder_owners():
    """In a container the root of the real computer has no name, only this number. So do all its other users, so this counts for folders only."""
    mapped = sensors.read("/proc/self/uid_map", "").split()
    return _owners() | ({65534} if mapped and mapped != ["0", "0", "4294967295"] else set())


def _private_group(number):
    """Many systems give everybody a group of their own. What this group may do, only its one member may do."""
    try:
        me, group = pwd.getpwuid(os.getuid()), grp.getgrgid(number)
        return me.pw_gid == number and me.pw_name == group.gr_name and set(group.gr_mem) <= {me.pw_name}
    except KeyError:
        return False


def _mine(place):
    """Nobody else can change this file, or put something else into this folder."""
    about = os.stat(place)
    if about.st_uid not in (_folder_owners() if stat.S_ISDIR(about.st_mode) else _owners()):
        return False
    # In a folder like /tmp everybody may create files, but only change the own ones.
    shared = stat.S_ISDIR(about.st_mode) and about.st_mode & stat.S_ISVTX
    return bool(shared) or not (about.st_mode & stat.S_IWOTH or about.st_mode & stat.S_IWGRP and not _private_group(about.st_gid))


def safe(file):
    """The real place of a program that nobody else can change or replace, or None. Otherwise somebody else would decide what runs here.

    Goes step by step from the root, because a link on the way may lie in a folder that is open to others."""
    here, todo, links = "/", os.path.abspath(file).split("/")[::-1], 0
    try:
        while todo:
            part = todo.pop()
            if part in ("", "."):
                continue
            if part == "..":
                here = os.path.dirname(here)
                continue
            if not _mine(here):
                return None
            place = os.path.join(here, part)
            about = os.lstat(place)
            if stat.S_ISLNK(about.st_mode):
                links += 1
                if about.st_uid not in _owners() or links > 20:
                    return None
                target = os.readlink(place)
                here = "/" if target.startswith("/") else here
                todo += target.split("/")[::-1]
            else:
                here = place
        return here if os.path.isfile(here) and _mine(here) and os.access(here, os.X_OK) else None
    except OSError:
        return None


def seconds(text):
    found = re.fullmatch(r"(\d{1,6})\s*([smh]?)", text.strip())
    return min(max(int(found[1]) * {"": 1, "s": 1, "m": 60, "h": 3600}[found[2]], 10), 86400) if found else 60


def about(file):
    """What the comments at the top say."""
    try:
        with open(file, "rb") as stream:
            text = stream.read(4096).decode("utf-8", "ignore")
    except OSError:
        text = ""
    said = dict(re.findall(r"^\W{0,4}noctra-(title|icon|every|bar|greeting):[ \t]*(.*)$", text, re.M))
    return {"title": clean(said.get("title", ""), 30) or file.name.partition(".")[0], "icon": clean(said.get("icon", ""), 2) or "󰐱",
            "every": seconds(said.get("every", "")), "bar": said.get("bar", "").strip() == "on", "greeting": said.get("greeting", "").strip() == "on"}


def found(taken):
    """{name: about} of all gadgets that may run. Names of Noctra stay with Noctra."""
    try:
        names = sorted({file.name.partition(".")[0] for file in FOLDER.iterdir()})[:200]
    except OSError:
        return {}
    result = {}
    for name in names:
        file = path(name)
        if file and name not in taken and safe(file):
            result[name] = {**about(file), "file": file}
    return dict(list(result.items())[:20])


def version(file):
    """A changed program is asked at once."""
    try:
        return str(os.stat(file).st_mtime_ns)
    except OSError:
        return ""


def ask(file, limit=SECONDS):
    """(exit code or None if it took too long, output, errors)"""
    try:
        child = subprocess.Popen([str(file)], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, cwd=os.path.expanduser("~"),
                                 start_new_session=True)
    except (OSError, ValueError) as error:
        return 126, "", str(error)
    out, end, code = {child.stdout: b"", child.stderr: b""}, time.monotonic() + limit, None
    streams = [child.stdout, child.stderr]
    try:
        while time.monotonic() < end:
            # Something it has started in the background may keep the line open. Nobody waits for that.
            over = child.poll() is not None
            ready = select.select(streams, [], [], 0 if over else min(max(end - time.monotonic(), 0), 0.1))[0] if streams else []
            for stream in ready:
                data = os.read(stream.fileno(), 4096)
                if not data:
                    streams.remove(stream)
                # The rest is read and thrown away, so that the program can come to its end.
                out[stream] = (out[stream] + data)[:LETTERS]
            if over and not ready:
                code = child.returncode
                break
            if not streams and not over:
                with contextlib.suppress(subprocess.TimeoutExpired):
                    child.wait(min(max(end - time.monotonic(), 0), 0.1))
    finally:
        # With everything it has started.
        with contextlib.suppress(OSError):
            os.killpg(child.pid, signal.SIGKILL)
        child.wait()
        child.stdout.close()
        child.stderr.close()
    return code, out[child.stdout].decode("utf-8", "replace"), out[child.stderr].decode("utf-8", "replace")


def tidy(text):
    """Lines without anything that could control the terminal, at most one tab in each."""
    text = re.sub(r"\x1b(?:\[[0-9;?]*[ -/]*[@-~]|\][^\x07\x1b]*(?:\x07|\x1b\\))", "", text)
    lines = []
    for line in text.split("\n")[:LINES]:
        left, tab, right = line.partition("\t")
        lines.append(clean(left, 400) + (tab + clean(right.replace("\t", " "), 100) if tab else ""))
    while lines and not lines[-1].strip():
        lines.pop()
    return lines


def value(file):
    place = safe(file)
    if place is None:
        return None
    code, text, _ = ask(place)
    return {"ok": code == 0, "lines": tidy(text) if code == 0 else []}


def create(name):
    """The file of a new gadget with an example inside."""
    FOLDER.mkdir(mode=0o700, parents=True, exist_ok=True)
    file = FOLDER / name
    with open(os.open(file, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o700), "w", encoding="utf-8") as stream:
        stream.write(TEMPLATE.format(title=name.capitalize().replace("_", " ")))
    return file
