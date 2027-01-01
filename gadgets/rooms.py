"""`noctra workspace`: remembers the sessions of tmux and builds them up again after a restart of the computer.

Only places are remembered: sessions, windows, panes, their folders and the names of the programs. Never what was typed or shown.
"""
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import time
from pathlib import Path

import noctra_gadgets as look
import sensors
from noctra_gadgets import ink, t

FOLDER = sensors.STATE / "workspaces"
KEEP = 5
# These start again. Everything else was started for a reason that nobody can know here, so its pane gets a shell.
PROGRAMS = {"nvim": "nvim .", "vim": "vim .", "hx": "hx .", "lazygit": "lazygit", "lazydocker": "lazydocker", "yazi": "yazi", "btop": "btop", "htop": "htop", "k9s": "k9s"}
# Since version 3.8 tmux writes JSON, before it was a line of numbers.
LAYOUT = re.compile(r"""[0-9a-f]{4},[0-9x,{}\[\]]{1,8000}|\{[A-Za-z0-9"%:,{}\[\]-]{1,40000}\}""")
FIELDS = ("session_name", "window_index", "window_name", "window_active", "window_layout", "window_width", "window_height", "automatic-rename", "pane_active",
          "pane_current_command", "session_last_attached", "pane_current_path", "@noctra_passing")


class Missing(Exception):
    """tmux does not answer."""


def plain(name):
    """tmux runs what stands in #( ) of a name, and a name can come from the folder of somebody else."""
    return re.sub(r"#(?!\[)", "##", name)


def tmux(*command, folder=None):
    # -u: a name with umlauts stays one, whatever the language of the system.
    try:
        # A new pane starts in the folder of this process. As an argument (-c) tmux would read formats in its name.
        done = subprocess.run(["tmux", "-u", *command], cwd=folder, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=10)
    except (OSError, subprocess.SubprocessError) as error:
        raise Missing(str(error)) from None
    if done.returncode:
        raise Missing(done.stderr.decode("utf-8", "replace"))
    return done.stdout.decode("utf-8", "surrogateescape").rstrip("\n")


def server():
    """Start and process of the running tmux, or None."""
    try:
        start, process = tmux("display-message", "-p", "#{start_time} #{pid}").split()
        return f"{int(start)}-{int(process)}"
    except (Missing, ValueError):
        return None


def whole(text, default=0):
    return int(text) if re.fullmatch(r"[0-9]{1,12}", text, re.A) else default


def look_around():
    """All sessions as they are now."""
    sessions = {}
    # tmux writes each field for a shell. The letter in front keeps empty ones.
    for line in tmux("list-panes", "-a", "-F", " ".join("x#{q:%s}" % name for name in FIELDS)).split("\n"):
        try:
            values = [one[1:] for one in shlex.split(line)]
        except ValueError:
            continue
        # The floating terminal and the servers of `noctra ssh --tiles` pass.
        if len(values) != len(FIELDS) or values[-1]:
            continue
        name, index, title, active, layout, w, h, automatic, here, program, last, folder, _ = values
        session = sessions.setdefault(name, {"name": name, "last": whole(last), "windows": {}})
        window = session["windows"].setdefault(whole(index), {"name": "" if automatic == "1" else title, "active": active == "1", "layout": layout,
                                                             "size": [whole(w, 80), whole(h, 24)], "panes": []})
        window["panes"].append({"folder": folder, "program": program, "active": here == "1"})
    return [{**one, "windows": [{"index": index, **window} for index, window in sorted(one["windows"].items())]} for one in sessions.values()]


def save():
    now = server()
    if not now:
        return
    sessions = look_around()
    if not sessions:
        return
    FOLDER.mkdir(parents=True, exist_ok=True, mode=0o700)
    sensors.write(FOLDER / f"{now}.json", json.dumps({"sessions": sessions}, ensure_ascii=True) + "\n")
    for old in files()[KEEP:]:
        old.unlink(missing_ok=True)


def files():
    """The newest first."""
    found = []
    for path in FOLDER.glob("*.json"):
        if re.fullmatch(r"\d+-\d+", path.stem, re.A):
            try:
                found.append((path.stat().st_mtime, path))
            except OSError:
                pass
    return [path for _, path in sorted(found, reverse=True)]


def text(value):
    """A text that can be passed on to a program."""
    if not isinstance(value, str) or b"\0" in os.fsencode(value):
        raise ValueError
    return value


def sound(session):
    """One session from the file, or None if it is not one."""
    try:
        windows = [{"index": min(max(int(one["index"]), 0), 99999), "name": text(one["name"]), "active": bool(one["active"]), "layout": text(one["layout"]),
                    "size": [min(max(int(one["size"][side]), 20), 1000) for side in (0, 1)],
                    "panes": [{"folder": text(pane["folder"]), "program": text(pane["program"]), "active": bool(pane["active"])} for pane in one["panes"]][:50]}
                   for one in session["windows"][:100] if one["panes"]]
        if windows and text(session["name"]):
            return {"name": session["name"], "last": int(session.get("last", 0)), "windows": windows}
    except (LookupError, TypeError, ValueError, AttributeError, ArithmeticError):
        pass
    return None


def booted():
    """When the computer was started, or 0."""
    if sensors.MAC:
        found = re.search(r"sec = (\d+)", sensors.run("/usr/sbin/sysctl", "-n", "kern.boottime") or "")
    else:
        found = re.search(r"^btime (\d+)", sensors.read("/proc/stat", ""), re.M)
    return int(found[1]) if found else 0


def alive(process, seen):
    """Another tmux that still runs is no earlier one. Before the start of the computer the number belonged to somebody else."""
    if seen < booted():
        return False
    name = sensors.read(f"/proc/{process}/comm") if os.path.isdir("/proc/self") else sensors.run("ps", "-o", "comm=", "-p", process)
    return os.path.basename((name or "").strip()).startswith("tmux")


def saved():
    """What earlier runs of tmux left behind: when it was seen last, and its sessions."""
    now, found = server(), []
    for path in files():
        process = path.stem.split("-")[1]
        # After a restart of the computer the running one can have the number of an old one.
        if path.stem != now and (now and process == now.split("-")[1] or not alive(process, path.stat().st_mtime)):
            try:
                sessions = sensors.load(path, {}).get("sessions")
            except RecursionError:
                continue
            sessions = [one for one in map(sound, sessions) if one] if isinstance(sessions, list) else []
            if sessions:
                found.append((path.stat().st_mtime, sessions))
    return found


def running():
    try:
        return set(tmux("list-sessions", "-F", "#{session_name}").split("\n"))
    except Missing:
        return set()


def folder(path):
    """The folder, or the next one above it that still exists."""
    place = Path(path)
    # Not Path.is_dir: it stops at a folder that is locked.
    while not (os.path.isdir(place) and os.access(place, os.X_OK)):
        if place == place.parent:
            return str(Path.home())
        place = place.parent
    return str(place) if place != place.parent or path == "/" else str(Path.home())


def build(session):
    """Creates one session. tmux gives numbers to everything new, so no name has to be found again."""
    first = session["windows"][0]
    w, h = first["size"]
    chosen = target = None
    for number, window in enumerate(session["windows"]):
        named = ["-n", plain(window["name"])] if window["name"] else []
        where = folder(window["panes"][0]["folder"])
        if number == 0:
            target, here, pane = tmux("new-session", "-d", "-P", "-F", "#{session_id} #{window_id} #{pane_id}", "-s", plain(session["name"]), "-x", str(w), "-y", str(h), *named, folder=where).split()
            try:
                tmux("move-window", "-s", here, "-t", f"{target}:{window['index']}")
            except Missing:
                pass  # It already is at this place.
        else:
            here, pane = tmux("new-window", "-d", "-P", "-F", "#{window_id} #{pane_id}", "-t", f"{target}:{window['index']}", *named, folder=where).split()
        panes = [pane]
        for one in window["panes"][1:]:
            try:
                panes.append(tmux("split-window", "-d", "-P", "-F", "#{pane_id}", "-t", panes[-1], folder=folder(one["folder"])))
                tmux("select-layout", "-t", here, "tiled")
            except Missing:
                break  # No room for another one.
        if len(panes) > 1 and len(panes) == len(window["panes"]) and LAYOUT.fullmatch(window["layout"]):
            try:
                tmux("select-layout", "-t", here, window["layout"])
            except Missing:
                pass
        for one, pane in zip(window["panes"], panes):
            if one["program"] in PROGRAMS and shutil.which(one["program"]):
                tmux("send-keys", "-t", pane, PROGRAMS[one["program"]], "Enter")
            if one["active"]:
                tmux("select-pane", "-t", pane)
        if window["active"]:
            chosen = here
    if chosen:
        tmux("select-window", "-t", chosen)
    return target


def when(moment):
    return time.strftime("%d.%m. %H:%M" if look.LANG != "en" else "%b %d, %H:%M", time.localtime(moment))


def restore(number):
    found = saved()
    if not 0 < number <= len(found):
        print("  " + t("rooms_none"))
        return 1
    there, latest, bad = running(), (-1, None), 0
    for session in found[number - 1][1]:
        name = sensors.clean(session["name"])
        if session["name"] in there:
            print("  " + ink("muted", f"· {name}  {t('rooms_there')}"))
            continue
        try:
            latest = max(latest, (session["last"], build(session)), key=lambda one: one[0])
            print("  " + ink("green", "✓ ") + name + ink("muted", "  " + ", ".join(sensors.clean(one["name"] or one["panes"][0]["program"], 20) for one in session["windows"][:8])))
        except Missing as error:
            bad += 1
            print("  " + ink("red", "✗ ") + name + ink("muted", "  " + sensors.clean(error)))
    sys.stdout.flush()
    if latest[1] and sys.stdin.isatty() and sys.stdout.isatty():
        os.execvp("tmux", ["tmux", "switch-client" if os.environ.get("TMUX") else "attach-session", "-t", latest[1]])
    return 1 if bad else 0


def offer():
    """A line for the list of projects, in the first half an hour after a start of tmux."""
    found, now = saved(), server()
    if not found or now and time.time() - int(now.split("-")[0]) > 1800:
        return
    missing = [one["name"] for one in found[0][1] if one["name"] not in running()]
    if missing:
        names = look.cut(sensors.clean(", ".join(missing)), 50)
        print(f"\t{ink('accent', '󰑓  ' + t('rooms_offer'), True)}  {ink('muted', when(found[0][0]) + ' · ' + names)}")


def listing():
    found = saved()
    print("  " + t("rooms_off" if look.CONF.get("workspaces") == "off" else "rooms_on"))
    for number, (moment, sessions) in enumerate(found, 1):
        print(f"\n  {ink('accent', str(number), True)}  {ink('fg', when(moment), True)}")
        for one in sessions:
            print("     " + sensors.clean(one["name"]) + ink("muted", "  " + ", ".join(sensors.clean(window["name"] or window["panes"][0]["program"], 20) for window in one["windows"][:8])))
    print("\n  " + ink("muted", t("rooms_hint") if found else t("rooms_none")))


def command(arguments):
    if arguments == ["save"]:
        try:
            save()
        except (Missing, OSError):
            return 1
    elif arguments == ["offer"]:
        offer()
    elif arguments == ["forget"]:
        for path in files():
            path.unlink(missing_ok=True)
        print("  " + ink("green", "✓ ") + t("rooms_forgotten"))
    elif not arguments:
        listing()
    elif arguments[0] == "restore" and len(arguments) < 3 and whole("".join(arguments[1:]) or "1"):
        return restore(whole("".join(arguments[1:]) or "1"))
    else:
        print("  " + t("rooms_usage"), file=sys.stderr)
        return 2
    return 0
