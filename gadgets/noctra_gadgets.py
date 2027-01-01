#!/usr/bin/env python3
"""Noctra gadgets: the live dashboard, the values in the bar of tmux and in the greeting, the focus timer and the tasks.

  noctra_gadgets.py dash [--once] | cat | bar <width> | welcome <width> | list | items | preview <name>
                    toggle <name> | switch on|off <name...> | places <name> | place <latitude;longitude;name>
                    world <zones...> | focus [minutes|stop] | todo [...] | refresh <name> | focus-wait <end>
                    status [...] | new <name> | test <name> | speed [history [clear]] [--json]
                    scene [--saver] [name|random|list] | workspace [restore [number]|forget|save|offer]
"""
import calendar
import ctypes
import datetime
import hashlib
import json
import locale
import math
import os
import re
import select
import shutil
import signal
import sys
import termios
import threading
import time
import tty
import unicodedata
import urllib.parse
from pathlib import Path
from zoneinfo import ZoneInfo

import own
import scene
import sensors
import status
from sensors import HOME, clean

NOW = datetime.datetime.now


# ── Texts ────────────────────────────────────────────────────────────
def language(conf):
    """The same order as i18n_detect in lib/i18n.sh."""
    env = os.environ
    code = env.get("NOCTRA_LANG") or conf.get("lang") or env.get("LC_ALL") or env.get("LC_MESSAGES") or env.get("LANG") or "en"
    code = re.split(r"[_.@-]", code)[0]
    return code if re.fullmatch(r"[a-z]+", code) and (HOME / "locales" / f"{code}.sh").is_file() else "en"


def load_texts(code):
    texts = {}
    for name in ("en", code):
        texts.update(re.findall(r"^MSG_(\w+)='([^']*)'", sensors.read(HOME / "locales" / f"{name}.sh", ""), re.M))
    return texts


CONF = sensors.settings()
LANG = language(CONF)
TEXTS = load_texts(LANG)


def t(key, *args):
    text = TEXTS.get(key, key)
    return text % args if args else text.replace("%%", "%")


# ── Colours and widths ───────────────────────────────────────────────
FALLBACK = {"bg": "#0f111a", "bg_alt": "#171a26", "bg_sel": "#2a3050", "fg": "#d5daf0", "fg_dim": "#a3abc9", "muted": "#7a83a6",
            "red": "#ff7a90", "orange": "#ffa86b", "yellow": "#f2cf7e", "green": "#93d98a", "cyan": "#6fd6d9", "blue": "#7fb0ff",
            "purple": "#b69bff", "pink": "#f596d0", "accent": "#b69bff"}
THEME = sensors.CACHE.parent / "theme"


def palette():
    return {**FALLBACK, **dict(re.findall(r'(\w+) = "(#[0-9a-fA-F]{6})"', sensors.read(THEME / "palette.lua", "")))}


PALETTE = palette()
RESET = "\x1b[0m"


def ink(color, text, bold=False, ground=None):
    values = scene.rgb(PALETTE.get(color, color)) if isinstance(color, str) else color
    back = "\x1b[48;2;%d;%d;%dm" % scene.rgb(PALETTE[ground]) if ground else ""
    return f"\x1b[{'1;' if bold else ''}38;2;{values[0]};{values[1]};{values[2]}m{back}{text}{RESET}"


def width(text):
    count = 0
    for c in re.sub(r"\x1b\[[0-9;]*m", "", text):
        if unicodedata.combining(c) or unicodedata.category(c) == "Cf" or c == "\ufe0f":
            continue
        # An older Python does not know the characters of the fine picture yet and takes them for wide ones.
        count += 2 if unicodedata.east_asian_width(c) in "WF" and not (0x1CC00 <= ord(c) <= 0x1CEBF or 0x1FB00 <= ord(c) <= 0x1FBFF) else 1
    return count


def cut(text, limit):
    """Plain text, shortened with a dot dot dot."""
    if width(text) <= limit:
        return text
    while text and width(text) > limit - 1:
        text = text[:-1]
    return text + "…" if limit > 0 else ""


def pad(text, size):
    return text + " " * max(size - width(text), 0)


def fit(text, size):
    """In a very narrow window a line loses its colours rather than its frame."""
    return text if width(text) <= size else cut(re.sub(r"\x1b\[[0-9;]*m", "", text), size)


def between(left, right, size):
    """One text at each end of the line. The left one gives way."""
    if width(left) + width(right) + 1 > size:
        left = cut(re.sub(r"\x1b\[[0-9;]*m", "", left), size - width(right) - 1)
    return left + " " * max(size - width(left) - width(right), 1) + right


def level(share):
    return "green" if share < 0.6 else "yellow" if share < 0.85 else "red"


def num(value, digits=1):
    text = f"{value:.{digits}f}"
    return text if LANG == "en" else text.replace(".", ",")


def size(value, digits=None):
    for unit in ("B", "KB", "MB", "GB", "TB"):
        if value < 1000 or unit == "TB":
            return f"{num(value, (1 if value < 10 and unit != 'B' else 0) if digits is None else digits)} {unit}"
        value /= 1024


def degrees(value, unit=True):
    if fahrenheit():
        value = value * 9 / 5 + 32
    return f"{round(value) + 0}°" + (("F" if fahrenheit() else "C") if unit else "")


def fahrenheit():
    return CONF.get("weather_unit") == "f"


def duration(hours):
    minutes = round(hours * 60)
    return f"{minutes // 60}:{minutes % 60:02d} h"


def bar(share, size_, color=None):
    """A line that fills up, from calm to alarming or in one colour."""
    share = min(max(share, 0), 1) * EASE[0]
    full, out = round(share * size_), []
    for i in range(size_):
        tone = scene.mix(*(scene.rgb(PALETTE[c]) for c in (color or ("blue", "pink"))), i / max(size_ - 1, 1))
        out.append(ink(tone, "━") if i < full else ink("bg_sel", "━"))
    return "".join(out)


EASE = [1.0]
DOTS = ((0x40, 0x04, 0x02, 0x01), (0x80, 0x20, 0x10, 0x08))


def graph(values, columns, rows, top=None, colors=("blue", "pink")):
    """A filled curve. Each character has two columns of four dots."""
    values = [0.0] * max(columns * 2 - len(values), 0) + list(values)[-columns * 2:]
    top = top or max(max(values), 1e-9)
    heights = [min(max(v / top, 0), 1) * rows * 4 * EASE[0] for v in values]
    lines = []
    for row in range(rows):
        base, tone = (rows - 1 - row) * 4, scene.mix(*(scene.rgb(PALETTE[c]) for c in colors), 1 - row / max(rows - 1, 1))
        line = ""
        for x in range(columns):
            mark = 0
            for side in (0, 1):
                for dot in range(4):
                    # The lowest dot is always there, so that a quiet curve is still a line.
                    if heights[x * 2 + side] > base + dot or base + dot == 0:
                        mark |= DOTS[side][dot]
            line += chr(0x2800 + mark)
        lines.append(ink(tone, line))
    return lines


def months():
    return t("g_months").split()


def weekdays():
    return t("g_weekdays").split()


def season(now):
    """In the south of the world it is the other way round."""
    place = sensors._place(CONF)
    month = now.month if not place or place[0] >= 0 else (now.month + 5) % 12 + 1
    return ("winter", "spring", "summer", "autumn")[month % 12 // 3]


SKIES = ((0, "wx_clear", "clear"), (2, "wx_mostly", "clouds"), (3, "wx_cloudy", "clouds"), (48, "wx_fog", "fog"), (57, "wx_drizzle", "rain"),
         (67, "wx_rain", "rain"), (77, "wx_snow", "snow"), (82, "wx_showers", "rain"), (86, "wx_snow", "snow"), (99, "wx_storm", "storm"))
ICONS = {"wx_clear": "󰖙", "wx_mostly": "󰖕", "wx_cloudy": "󰖐", "wx_fog": "󰖑", "wx_drizzle": "󰖗", "wx_rain": "󰖖", "wx_snow": "󰖘",
         "wx_showers": "󰖖", "wx_storm": "󰖓"}


def sky(code, day=True):
    """Text, icon and picture for a weather code of the WMO."""
    key, picture = next(((k, p) for last, k, p in SKIES if code <= last), ("wx_cloudy", "clouds"))
    return t(key), "󰖔" if key == "wx_clear" and not day else ICONS[key], picture


# ── Fine or economical ───────────────────────────────────────────────
ANSWER = [""]
KEYS = re.compile(r"\x1bP>[^\x1b]*\x1b\\|\x1b\[[<=>?]?[0-9;]*[ -/]*[@-~]|\x1bO[ -~]|\x1b[^\x1b\[O]|[\s\S]")


def split_keys(text):
    """Keys, and the start of an answer of the terminal whose end is still on the way. An answer is one piece, never letters."""
    open_ = re.search(r"\x1b(?:P(?:>[^\x1b\x03]*\x1b?)?|\[[<=>?]?[0-9;]*)$|(?<=\x1b\\)\x1b$", text)
    rest = text[open_.start():] if open_ and len(text) - open_.start() < 4096 else ""
    return KEYS.findall(text[:len(text) - len(rest)]), rest


def ask_terminal(stdin):
    """Name and version from the terminal itself. Every terminal answers the second question, so nobody waits for long."""
    if os.environ.get("TMUX"):
        return ""
    sys.stdout.write("\x1b[>0q\x1b[c")
    sys.stdout.flush()
    text, end = "", time.monotonic() + 1
    while not re.search(r"\x1b\[\?[0-9;]*c", text) and time.monotonic() < end:
        if select.select([stdin], [], [], 0.1)[0]:
            text += os.read(stdin, 256).decode("utf-8", "ignore")
    found = re.search(r"\x1bP>\|([^\x1b]*)", text)
    ANSWER[0] = found[1][:100] if found else ""
    # What was typed in the meantime counts.
    return text


def terminal():
    """Name and version of the program that draws in the end. In tmux that is the one of the client, not of the first shell."""
    env = os.environ
    if env.get("TMUX"):
        return (sensors.run("tmux", "display-message", "-p", "#{client_termname} #{client_termtype}", timeout=2) or "").lower()
    vte = env.get("VTE_VERSION")
    return (ANSWER[0] or (f"vte({vte})" if vte else "")).lower()


def finest():
    """Octants where the terminal is known to draw them, else quadrants, which every font has."""
    found = re.search(r"(vte|kitty|foot|ghostty)[ (]+(\d{1,6})(?:\.(\d{1,6}))?", terminal())
    first = {"vte": (8000, 0), "kitty": (0, 40), "foot": (1, 20), "ghostty": (1, 2)}
    if not found or (int(found[2]), int(found[3] or 0)) < first[found[1]]:
        return "quadrant"
    if os.environ.get("TMUX"):
        # tmux counts columns with the tables of the system. Old ones do not know these characters.
        try:
            locale.setlocale(locale.LC_CTYPE, "")
            if ctypes.CDLL(None).wcwidth(0x1CD00) != 1:
                return "quadrant"
        except (OSError, AttributeError, locale.Error):
            return "quadrant"
    return "octant"


def fine_wanted(battery=None):
    choice = CONF.get("gadgets_quality", "auto")
    if choice in ("high", "eco"):
        return choice == "high"
    return not os.environ.get("SSH_CONNECTION") and not (battery and battery[1] == "left")


# ── Data ─────────────────────────────────────────────────────────────
class Data:
    """The values of all gadgets. In the dashboard every source has a thread of its own, so a slow one holds up nobody."""
    EVERY = {"rates": 1, "memory": 2, "temperature": 3, "gpu": 2, "battery": 10, "disk": 30, "media": 2, "top": 2, "weather": 30, "agenda": 20,
             "git": 30, "containers": 5, "github": 60, "status": 15}

    def __init__(self, stored=True):
        self.rates, self.processes, self.value = sensors.Rates(stored), sensors.Processes(), {}
        self.on = sensors.enabled(CONF)
        self.wake = threading.Event()

    def fetch(self, name, wait):
        if name == "rates":
            self.rates.update()
            return True
        if name in sensors.SLOW:
            # While somebody is watching, a commit should make the cat happy soon.
            return sensors.cached(name, 60 if name == "git" and wait else sensors.SLOW[name][0], wait)
        return {"memory": sensors.memory, "temperature": sensors.temperature, "gpu": sensors.gpu, "battery": sensors.battery,
                "disk": sensors.disks, "media": sensors.media, "top": self.processes.top}[name]()

    def needed(self, name):
        users = {"rates": ("cpu", "network", "cat"), "temperature": ("cpu",), "battery": ("battery", "cat"), "media": ("media", "cat"),
                 "weather": ("weather",) if sensors._place(CONF) else (), "agenda": ("agenda",) if sensors.CALENDARS.exists() else (),
                 "status": ("status",) if status.FILE.exists() else ()}.get(name, (name,))
        return any(user in self.on for user in users)

    def once(self, names, wait=False):
        for name in names:
            if self.needed(name):
                self.value[name] = self.fetch(name, wait)

    def start(self):
        for name in self.EVERY:
            threading.Thread(target=self._loop, args=(name,), daemon=True).start()

    def _loop(self, name):
        while True:
            if self.needed(name):
                try:
                    self.value[name] = self.fetch(name, True)
                except Exception:  # One broken source must not end the others, it is simply not shown.
                    self.value[name] = None
            self.wake.wait(self.EVERY[name])

    def get(self, name):
        return self.value.get(name)


# ── Appointments ─────────────────────────────────────────────────────
def appointments(data, days=7):
    """[start, end, whole day?, title, place, number of the calendar], what is over is left out."""
    now = time.time()
    last = datetime.datetime.combine(datetime.date.today() + datetime.timedelta(days), datetime.time()).timestamp()
    found = [[*event, i] for i, part in enumerate((data.get("agenda") or {}).values()) for event in part["events"]]
    return sorted((event for event in found if (event[1] > now or event[0] >= now) and event[0] < last), key=lambda e: (e[0], not e[2], e[3]))


def day_name(day):
    ahead = (day - datetime.date.today()).days
    return t("ag_today") if ahead <= 0 else t("ag_tomorrow") if ahead == 1 else t("ag_day", weekdays()[day.weekday()], day.day, months()[day.month - 1])


def agenda_lines(events, w, places=False):
    """Appointments below the name of their day. One that lasts several days is below the first of them that is not over."""
    lines, before, now = [], None, time.time()
    for start, end, whole, title, place, number in events:
        day = max(datetime.date.fromtimestamp(start), datetime.date.today())
        if day != before:
            lines.append(ink("fg", day_name(day), True))
            before = day
        tone = ("blue", "pink", "green", "orange", "cyan", "purple", "yellow", "red")[number % 8]
        when = t("ag_whole") if whole else time.strftime("%H:%M", time.localtime(start))
        running = not whole and start <= now
        soon = "" if whole else ink("green", t("ag_until", time.strftime("%H:%M", time.localtime(end)))) if running else \
            ink("orange", t("ag_in", minutes(start - now))) if start - now < 3600 else ""
        left = ink(tone, "▎") + pad(ink("green" if running else "fg_dim", when), max(5, width(t("ag_whole")))) + " "
        room = w - width(left) - (width(soon) + 1 if soon else 0)
        lines.append(between(left + ink("fg", cut(title or "–", room)), soon, w))
        if places and place:
            lines.append(" " * width(left) + ink("muted", cut(place, w - width(left))))
    return lines


def minutes(seconds):
    return max(1, int(seconds / 60 + 0.99))


def next_one(data, within):
    """The next appointment with a time, not one that has been running for long."""
    now = time.time()
    return next((e for e in appointments(data, 2) if not e[2] and now - 300 < e[0] < now + within), None)


# ── One line: bar of tmux and greeting ───────────────────────────────
def short(name, data):
    """[icon, colour of the icon, text, colour of the text] or None. Nothing to say means nothing to show."""
    rates = data.rates
    if name == "cat":
        return ["", "orange", scene.face(cat_mood(data)), "orange"]
    if name == "focus":
        running, _ = sensors.focus()
        return running and ["󰔛", "red", t("focus_left", max(1, int((running[0] - time.time()) / 60 + 0.99))), "fg"]
    if name == "weather":
        w = data.get("weather")
        if not w:
            return None
        text, icon, _ = sky(w["code"], w["day"])
        return [icon, "yellow" if w["day"] else "blue", f"{degrees(w['temperature'], False)}", "fg"]
    if name == "agenda":
        # Only the time: a title does not belong on a screen that others see.
        event = next_one(data, 3600)
        if not event:
            return None
        left = event[0] - time.time()
        return ["󰃰", "red" if left < 300 else "orange", time.strftime("%H:%M", time.localtime(event[0])) + (f" · {t('ag_in', minutes(left))}" if left > 0 else ""), "fg"]
    if name == "cpu" and rates.cpu is not None:
        return ["󰻠", "blue", f"{round(rates.cpu * 100)}%", level(rates.cpu) if rates.cpu >= 0.6 else "fg_dim"]
    if name == "memory" and data.get("memory"):
        share = data.get("memory")[0] / data.get("memory")[1]
        return ["󰍛", "purple", f"{round(share * 100)}%", level(share) if share >= 0.6 else "fg_dim"]
    if name == "network" and rates.net:
        got, sent = rates.net
        return ["󰕒", "pink", f"{size(sent)}/s", "fg_dim"] if got is None else ["󰇚", "cyan", f"{size(got)}/s", "fg_dim"]
    if name == "gpu" and data.get("gpu"):
        return ["󰢮", "green", f"{round(data.get('gpu')[0] * 100)}%", "fg_dim"]
    if name == "battery" and data.get("battery"):
        percent, state, _ = data.get("battery")
        icon = "󰂄" if state == "charging" else "󰁹" if percent > 80 else "󰁾" if percent > 35 else "󰁻"
        return [icon, "red" if percent <= 15 and state == "left" else "green", f"{percent}%", "red" if percent <= 15 and state == "left" else "fg_dim"]
    if name == "media" and data.get("media") and data.get("media")[0]:
        return ["󰎈", "pink", cut(data.get("media")[1], 24), "fg_dim"]
    if name == "todo" and sensors.todos():
        return ["󰄱", "yellow", str(len(sensors.todos())), "fg_dim"]
    if name == "github" and (data.get("github") or {}).get("review"):
        return ["󰊤", "orange", str(len(data.get("github")["review"])), "fg"]
    if name == "status":
        # Good news is no news.
        count = sum(one["state"] == "bad" for one in (data.get("status") or {}).values())
        return ["󰒎", "red", t("st_count", count), "red"] if count else None
    if name in OWN:
        lines = (data.get(name) or {}).get("lines") or [""]
        tone, text = own_colour(lines[0].replace("\t", " "))
        return [OWN[name]["icon"], "accent", cut(text, 30), "fg_dim" if tone == "fg" else tone] if text and not text.startswith(":") else None
    if name == "disk" and data.get("disk"):
        _, used, total, _ = data.get("disk")[0]
        return ["󰋊", "red", f"{round(used / total * 100)}%", "red"] if used / total >= 0.9 else None
    return None


def long(name, data):
    """For the greeting, where there is room for a word."""
    if name == "weather" and data.get("weather"):
        w = data.get("weather")
        text, icon, _ = sky(w["code"], w["day"])
        return [icon, "yellow" if w["day"] else "blue", f"{degrees(w['temperature'])} {text}", "fg_dim"]
    if name == "agenda":
        count = sum(event[0] < datetime.datetime.combine(datetime.date.today() + datetime.timedelta(1), datetime.time()).timestamp()
                    for event in appointments(data, 1))
        return ["󰃰", "orange", t("ag_count", count), "fg_dim"] if count else None
    if name == "disk" and data.get("disk"):
        return ["󰋊", "cyan", t("g_free", size(data.get("disk")[0][3])), "fg_dim"]
    if name == "git" and data.get("git"):
        count = data.get("git").get(str(datetime.date.today()), 0)
        return ["󰊢", "orange", t("git_today", count), "fg_dim"] if count else None
    if name == "todo" and sensors.todos():
        return ["󰄱", "yellow", t("todo_open", len(sensors.todos())), "fg_dim"]
    if name == "containers" and data.get("containers"):
        return ["󰡨", "blue", str(len(data.get("containers"))), "fg_dim"]
    return short(name, data)


BAR = ("cat", "focus", "agenda", "status", "weather", "cpu", "memory", "battery", "github", "todo", "network", "gpu", "disk", "media")
WELCOME = ("cat", "weather", "agenda", "status", "cpu", "memory", "battery", "disk", "todo", "git", "github", "containers")
SOURCES = {"cat": ("rates", "battery", "media"), "cpu": ("rates",), "network": ("rates",)}


def line(names, data, room, form, paint):
    """As many gadgets as fit, the most important ones first."""
    out, used = [], 0
    for name in names:
        if name not in data.on:
            continue
        try:
            part = form(name, data)
        except (KeyError, IndexError, TypeError, ValueError, AttributeError, ZeroDivisionError):
            part = None  # A value in the cache that an older version has written differently.
        if not part:
            continue
        icon, tone, text, color = part
        need = width(text) + (2 if icon else 0) + 2
        if used + need > room:
            continue
        used += need
        out.append((paint(tone, icon + " ") if icon else "") + paint(color, text))
    return out


def tmux_paint(color, text):
    # "#" starts a command or a format in tmux, two of them are the letter.
    return f"#[fg={PALETTE[color]}]" + text.replace("#", "##")


def cat_mood(data, happy=False):
    now = NOW()
    song = data.get("media")
    return scene.mood(data.rates.cpu, now.hour, data.get("battery"), bool(song and song[0]), sensors.focus()[0] is not None, happy, time.time())


def one_line(names, room, form, paint, gap):
    data = Data()
    if "off" in (CONF.get("gadgets"), CONF.get("gadgets_bar" if names is BAR else "gadgets_welcome")):
        return ""
    wanted = {source for name in names if name in data.on for source in SOURCES.get(name, (name,))}
    data.once([name for name in Data.EVERY if name in wanted])
    return gap.join(line(names, data, room, form, paint))


# ── Cards of the dashboard ───────────────────────────────────────────
DIGITS = {"0": "█▀█|█ █|▀▀▀", "1": "▀█ | █ |▀▀▀", "2": "▀▀█|█▀▀|▀▀▀", "3": "▀▀█| ▀█|▀▀▀", "4": "█ █|▀▀█|  ▀", "5": "█▀▀|▀▀█|▀▀▀",
          "6": "█▀▀|█▀█|▀▀▀", "7": "▀▀█|  █|  ▀", "8": "█▀█|█▀█|▀▀▀", "9": "█▀█|▀▀█|▀▀▀", ":": " |▀|▀", "-": "   |▀▀▀|   ", "°": "█▀█|▀▀▀|   ", ".": " | |▀", ",": " | |▀"}


def big(text, colors=("pink", "blue")):
    rows = [" ".join(DIGITS[c].split("|")[row] for c in text) for row in range(3)]
    return [ink(scene.mix(*(scene.rgb(PALETTE[c]) for c in colors), row / 2), rows[row], True) for row in range(3)]


def card_clock(d, w):
    now = NOW()
    iso = now.isocalendar()
    name = weekdays()[now.weekday()]
    return [*big(now.strftime("%H:%M:%S" if w >= 31 else "%H:%M")), "",
            ink("fg", t("g_date", name, now.day, months()[now.month - 1], now.year)) + ink("muted", f"  {t('g_week', iso[1])}")]


def card_weather(d, w):
    now = d.get("weather")
    if not sensors._place(CONF):
        return [ink("fg_dim", part) for part in wrap(t("wx_need_place"), w)]
    if not now:
        return [ink("fg_dim", t("g_wait"))]
    text, icon, _ = sky(now["code"], now["day"])
    unit = f"{round(now['wind'] / 1.609)} mph" if fahrenheit() else f"{round(now['wind'])} km/h"
    digits = big(degrees(now["temperature"], False), ("yellow", "orange"))
    side = [ink("yellow", icon + " ") + ink("fg", text, True), ink("fg_dim", t("wx_feels", degrees(now["feels"]))),
            ink("fg_dim", f"󰖝 {unit}  󰖌 {now['humidity']}%")]
    left = max(map(width, digits)) + 3
    lines = [pad(a, left) + b if left + width(b) <= w else a for a, b in zip(digits, side)]
    if len(now["hours"]) > 2:
        low, high = min(now["hours"]), max(now["hours"])
        count = max(w - 12, 8)
        curve = [0.15 + (now["hours"][min(int(i * len(now["hours"]) / (count * 2)), len(now["hours"]) - 1)] - low) / max(high - low, 1) * 0.85
                 for i in range(count * 2)]
        first, second = graph(curve, count, 2, 1, ("orange", "yellow"))
        lines += ["", first + ink("fg_dim", f"  {degrees(high, False):>4} 󰁝"), second + ink("fg_dim", f"  {degrees(low, False):>4} 󰁅")]
        wet = max(now["rain"][:12], default=0)
        lines.append(between(ink("muted", f"24 h  󰖗 {round(wet)}%"), ink("muted", f"󰖜 {now['sun'][0]}  󰖛 {now['sun'][1]}"), w))
    days = []
    for weekday, code, high, low in now["days"][1:]:
        days.append(ink("fg_dim", f"{weekdays()[weekday][:2]} ") + ink("yellow", sky(code)[1] + " ") + ink("fg", degrees(high, False)) + ink("muted", f"/{degrees(low, False)}"))
    row = ""
    for day in days:
        if row and width(row) + width(day) + 2 > w:
            lines.append(row)
            row = ""
        row += ("  " if row else "") + day
    return [*lines, row, ink("muted", cut(f"{now['place']} · Open-Meteo.com", w))]


def card_agenda(d, w):
    if not sensors.CALENDARS.exists():
        return None
    data = d.get("agenda")
    if data is None:
        return [ink("fg_dim", t("g_wait"))]
    lines = agenda_lines(appointments(d), w)
    lines = lines[:9] + [ink("muted", "…")] if len(lines) > 10 else lines or [ink("fg_dim", part) for part in wrap(t("ag_none"), w)]
    return lines + [ink("yellow", cut(t("ag_failed", part["name"]), w)) for part in data.values() if not part["ok"]]


def card_cpu(d, w):
    rates = d.rates
    if rates.cpu is None:
        return None
    heat, load = d.get("temperature"), sensors.load_average()
    facts = [f"{round(heat)}°C" if heat and not fahrenheit() else degrees(heat) if heat else "",
             t("g_load", num(load[0], 2)) if load else ""]
    lines = [between(ink(level(rates.cpu), f"{round(rates.cpu * 100)}%", True), ink("muted", " · ".join(f for f in facts if f)), w)]
    lines += graph(rates.history["cpu"], w, 3, 1)
    cores = "".join(ink(level(c), "▁▂▃▄▅▆▇█"[min(int(c * 8), 7)] + (" " if len(rates.cores) * 2 <= w else "")) for c in rates.cores[:w])
    return [*lines, cores]


def card_memory(d, w):
    m = d.get("memory")
    if not m:
        return None
    lines = [between(ink(level(m[0] / m[1]), f"{round(m[0] / m[1] * 100)}%", True), ink("fg_dim", f"{size(m[0], 1)} / {size(m[1], 0)}"), w), bar(m[0] / m[1], w)]
    if m[3]:
        lines += [between(ink("muted", "Swap"), ink("muted", f"{size(m[2], 1)} / {size(m[3], 0)}"), w), bar(m[2] / m[3], w, ("cyan", "blue"))]
    return lines


def card_network(d, w):
    if not d.rates.net:
        return None
    down, up = d.rates.net
    history = d.rates.history
    receive = [] if down is None else graph(history["rx"], w, 2, max([10_000, *history["rx"][-w * 2:]]), ("blue", "cyan"))
    return [between(ink("cyan", "󰇚 ") + ink("fg", f"{size(down)}/s", True) if receive else "", ink("fg", f"{size(up)}/s", True) + ink("pink", " 󰕒"), w),
            *receive, *graph(history["tx"], w, 1, max([10_000, *history["tx"][-w * 2:]]), ("pink", "pink"))]


def card_gpu(d, w):
    g = d.get("gpu")
    if not g:
        return None
    memory = f"{size(g[2], 1)} / {size(g[3], 0)}" if g[2] is not None and g[3] else ""
    return [between(ink(level(g[0]), f"{round(g[0] * 100)}%", True), ink("fg_dim", cut(g[1], w - 6)), w), bar(g[0], w, ("green", "yellow")),
            *([ink("muted", memory)] if memory else [])]


def card_battery(d, w):
    b = d.get("battery")
    if not b:
        return None
    text = t({"charging": "bat_charging", "left": "bat_left", "full": "bat_full"}[b[1]])
    return [between(ink("red" if b[0] <= 15 else "yellow" if b[0] <= 35 else "green", f"{b[0]}%", True),
                    ink("fg_dim", text + (f" · {duration(b[2])}" if b[2] else "")), w), bar(b[0] / 100, w, ("red", "green") if b[0] <= 35 else ("cyan", "green"))]


def card_disk(d, w):
    lines = []
    for name, used, total, free in d.get("disk") or []:
        lines += [between(ink("fg", name, True), ink("fg_dim", f"{t('g_free', size(free))} / {size(total)}"), w), bar(used / total, w, ("cyan", "red") if used / total > 0.85 else ("blue", "cyan"))]
    return lines or None


def card_focus(d, w):
    running, done = sensors.focus()
    today = ink("muted", t("focus_today", done))
    if not running:
        return [ink("fg_dim", part) for part in wrap(t("focus_idle"), w)] + [today]
    left = max(running[0] - time.time(), 0)
    return [*big(f"{int(left // 60):02d}:{int(left % 60):02d}", ("red", "orange")), "", bar(1 - left / (running[1] * 60), w, ("red", "orange")), today]


def card_todo(d, w):
    items = sensors.todos()
    if not items:
        return [ink("fg_dim", part) for part in wrap(t("todo_none"), w)]
    lines = [ink("yellow", "󰄱 ") + ink("muted", f"{i} ") + ink("fg", cut(item, w - 5)) for i, item in enumerate(items[:6], 1)]
    return lines + ([ink("muted", f"+{len(items) - 6}")] if len(items) > 6 else [])


def card_media(d, w):
    song = d.get("media")
    if not song:
        return None
    lines = [ink("pink", "󰐊 " if song[0] else "󰏤 ") + ink("fg", cut(song[1], w - 2), True), ink("fg_dim", cut(song[2], w))]
    if song[4] > 0:
        clock = [f"{int(s // 60)}:{int(s % 60):02d}" for s in (song[3], song[4])]
        lines += [bar(song[3] / song[4], w, ("pink", "purple")), between(ink("muted", clock[0]), ink("muted", clock[1]), w)]
    return lines


def card_git(d, w):
    days = d.get("git")
    if days is None:
        return [ink("fg_dim", t("g_wait"))]
    today = datetime.date.today()
    count = lambda day: days.get(str(day), 0)  # noqa: E731
    streak, day = 0, today if count(today) else today - datetime.timedelta(1)
    while count(day):
        streak, day = streak + 1, day - datetime.timedelta(1)
    weeks = min((w - 3) // 2, 26)
    monday = today - datetime.timedelta(today.weekday() + 7 * (weeks - 1))
    lines = [between(ink("fg", t("git_today", count(today)), True), ink("orange", f"󰈸 {t('git_streak', streak)}") if streak > 1 else "", w)]
    for weekday in range(7):
        row = ink("muted", f"{weekdays()[weekday][:2]} " if weekday in (0, 2, 4) else "   ")
        for week in range(weeks):
            day = monday + datetime.timedelta(week * 7 + weekday)
            amount = count(day)
            tone = scene.mix(scene.rgb(PALETTE["bg_sel"]), scene.rgb(PALETTE["green"]), (0, 0.4, 0.65, 0.82, 1)[(amount > 0) + (amount > 2) + (amount > 5) + (amount > 9)])
            row += ink(tone, "■ ") if day <= today else "  "
        lines.append(row)
    return lines


def card_calendar(d, w):
    now = datetime.date.today()
    lines = [ink("fg", f"{months()[now.month - 1]} {now.year}", True), ink("muted", " ".join(f"{day[:2]:>2}" for day in weekdays()))]
    for week in calendar.Calendar().monthdayscalendar(now.year, now.month):
        lines.append(" ".join("  " if not day else ink("bg", f"{day:>2}", True, "accent") if day == now.day else
                              ink("muted" if i > 4 else "fg_dim", f"{day:>2}") for i, day in enumerate(week)))
    return lines


def card_top(d, w):
    rows = d.get("top")
    return rows and [between(ink("fg_dim", cut(name, w - 18)), ink(level(load / 100), f"{num(load, 0):>4}%") + ink("muted", f"{size(used):>8}"), w)
                     for load, used, name in rows[:6]]


def card_containers(d, w):
    rows = d.get("containers")
    return rows and [between(ink("blue", "󰡨 ") + ink("fg_dim", cut(row[0], w - 16)), ink("muted", cut(row[2], 13)), w) for row in rows[:6]]


def zones(conf):
    result = []
    for name in conf.get("world_zones", "").split(","):
        try:
            result.append((clean(name.split("/")[-1].replace("_", " "), 24), ZoneInfo(name)))
        except (ValueError, OSError, KeyError):
            continue
    return result[:8]


def card_world(d, w):
    here, lines = NOW().astimezone(), []
    for name, zone in zones(CONF):
        there = here.astimezone(zone)
        days = (there.date() - here.date()).days
        lines.append(between(ink("yellow" if 6 <= there.hour < 20 else "blue", "󰖙 " if 6 <= there.hour < 20 else "󰖔 ") + ink("fg_dim", name),
                             ink("fg", there.strftime("%H:%M"), True) + ink("muted", f" {days:+d}" if days else "   "), w))
    return lines or None


def card_github(d, w):
    data = d.get("github")
    if not data:
        return [ink("fg_dim", part) for part in wrap(t("gh_none"), w)] if data is None else None
    lines = []
    for key in ("review", "mine"):
        lines.append(ink("orange" if key == "review" else "fg", t(f"gh_{key}", len(data[key])), key == "review" and bool(data[key])))
        lines += [ink("muted", f"#{number} ") + ink("fg_dim", cut(f"{repo}: {title}", w - len(str(number)) - 2)) for number, title, repo in data[key][:3]]
    return lines


def status_line(one, w):
    """One website or repository."""
    state, why = one["state"], one["why"]
    tone = {"ok": "green", "bad": "red", "wait": "yellow"}.get(state, "muted")
    days = one.get("days", 999)
    if state == "ok" and days < 14:
        tone, text = "yellow", t("st_cert", max(days, 0))
    elif why.isdigit():
        text = f"{one['ms']} ms" if state == "ok" else why
    else:
        text = t(f"st_{why}")
    return between(ink(tone, "● ") + ink("fg", one["name"]), ink(tone if tone != "green" else "fg_dim", text), w)


def card_status(d, w):
    if not status.FILE.exists():
        return None
    data = d.get("status")
    if data is None:
        return [ink("fg_dim", t("g_wait"))]
    # Trouble comes first.
    order = {"bad": 0, "wait": 1}
    rows = sorted(data.values(), key=lambda one: order.get(one["state"], 2))
    return [status_line(one, w) for one in rows[:12]] + ([ink("muted", f"+{len(rows) - 12}")] if len(rows) > 12 else [])


def own_colour(text):
    found = re.match(r":(red|orange|yellow|green|cyan|blue|purple|pink|muted)(?: +|$)", text)
    return (found[1], text[found.end():]) if found else ("fg", text)


def own_line(text, w):
    """One line of a program of the user: a bar, a curve or text."""
    found = re.match(r":(bar|graph) +(.*)", text)
    if found:
        values = []
        for word in found[2].split()[:1000]:
            try:
                values.append(min(max(float(word), -1e300), 1e300))
            except ValueError:
                continue
        values = [value for value in values if not math.isnan(value)]
        if values:
            if found[1] == "bar":
                return [bar(values[0] / 100, w)]
            # A few values fill the whole width, of many the last ones count.
            count = w * 2
            if len(values) < count:
                values = [values[i * len(values) // count] for i in range(count)]
            return graph([max(value, 0) for value in values], w, 2)
    tone, rest = own_colour(text)
    left, _, right = rest.partition("\t")
    return [between(ink(tone, left), ink("fg_dim", cut(right, w // 2)), w) if right else ink(tone, cut(left, w))]


def card_own(name, d, w):
    data = d.get(name)
    if not data:
        # Deleted, or not safe any more, while the dashboard is open.
        return [ink("fg_dim", t("g_wait"))] if name not in OWN or own.safe(OWN[name]["file"]) else None
    if not data["ok"]:
        return [ink("yellow", part) for part in wrap(t("own_failed", name), w)]
    return [row for text in data["lines"] for row in own_line(text, w)] or None


def wrap(text, w):
    lines = [""]
    for word in text.split():
        if lines[-1] and width(lines[-1]) + 1 + width(word) > w:
            lines.append("")
        lines[-1] += (" " if lines[-1] else "") + word
    return [cut(part, w) for part in lines]


CARDS = {"clock": card_clock, "weather": card_weather, "agenda": card_agenda, "cpu": card_cpu, "memory": card_memory, "network": card_network, "gpu": card_gpu,
         "battery": card_battery, "disk": card_disk, "focus": card_focus, "todo": card_todo, "media": card_media, "git": card_git,
         "calendar": card_calendar, "top": card_top, "containers": card_containers, "world": card_world, "github": card_github,
         "status": card_status}
SIGN = {"cat": "󰄛", "sky": "󰖘", "clock": "󰥔", "weather": "󰖕", "agenda": "󰃰", "cpu": "󰻠", "memory": "󰍛", "network": "󰛳", "gpu": "󰢮", "battery": "󰁹", "disk": "󰋊",
        "focus": "󰔛", "todo": "󰄱", "media": "󰎈", "git": "󰊢", "calendar": "󰃭", "top": "󰓅", "containers": "󰡨", "world": "󰇧", "github": "󰊤", "status": "󰒎"}


# ── Gadgets of the user ──────────────────────────────────────────────
OWN = {}


def adopt():
    """Programs of the user become gadgets like all the others."""
    global BAR, WELCOME
    for name, about in own.found({*sensors.GADGETS, *Data.EVERY, "all", "bar", "welcome", "quality"}).items():
        file = about["file"]
        OWN[name] = about
        sensors.GADGETS[name] = True
        sensors.SLOW[name] = (about["every"], lambda file=file: own.value(file))
        sensors.KEYS[name] = lambda file=file: own.version(file)
        Data.EVERY[name] = min(max(about["every"] // 4, 2), 30)
        CARDS[name] = lambda d, w, name=name: card_own(name, d, w)
        SIGN[name] = about["icon"]
        if about["bar"]:
            BAR += (name,)
        if about["greeting"]:
            WELCOME += (name,)


def title(name):
    return OWN[name]["title"] if name in OWN else t("g_" + name)


def frame(name, lines, w):
    title_ = cut(f"{SIGN[name]} {title(name)}", w - 6)
    edge = lambda text: ink("bg_sel", text)  # noqa: E731
    return [edge("╭─ ") + ink("accent", title_, True) + edge(" " + "─" * (w - width(title_) - 5) + "╮"),
            *(edge("│ ") + pad(fit(text, w - 4), w - 4) + edge(" │") for text in lines), edge("╰" + "─" * (w - 2) + "╯")]


# ── Landscape ────────────────────────────────────────────────────────
class Landscape:
    def __init__(self, data):
        self.data, self.happy_until, self.before = data, 0, None
        self.finest = None
        self.cat, self.moves = None, False

    def cheer(self):
        self.happy_until = time.time() + 4

    def watch(self):
        """A commit, a finished task and a finished session are a reason to be happy."""
        git = self.data.get("git")
        now = ((git or {}).get(str(datetime.date.today()), 0) if git is not None else None, len(sensors.todos()), sensors.focus()[1])
        old, self.before = self.before, now
        if old and ((None not in (old[0], now[0]) and now[0] > old[0]) or now[1] < old[1] or now[2] > old[2]):
            self.cheer()

    def fine(self):
        if not fine_wanted(self.data.get("battery")):
            return ""
        self.finest = self.finest or finest()
        return self.finest

    def lines(self, w, h):
        d, now = self.data, NOW()
        cat = cat_mood(d, time.time() < self.happy_until) if "cat" in d.on else None
        picture, weather = None, d.get("weather")
        if "sky" in d.on:
            picture = sky(weather["code"])[2] if weather and "weather" in d.on else "season"
        still = (THEME / "still").exists()
        moment = 2.0 if still else time.monotonic()
        if cat:
            # With animations off, or at the first look, it simply is where it belongs.
            if self.cat is None or still:
                self.cat = scene.Cat(cat, w)
                if not still and self.moves:
                    low, high = self.cat.edges()
                    self.cat.place = self.cat.random.uniform(low, max(high - 11, low))
            self.cat.step(moment, cat, w)
            cat = self.cat.mood
        view = scene.Scene(PALETTE, w, h, 'kind = "light"' in sensors.read(THEME / "palette.lua", ""), self.fine())
        rows = view.draw(moment, picture, self.cat if cat else None, d.rates.cpu or 0, now.hour + now.minute / 60, season(now))
        return rows, t(f"cat_{cat}") if cat else ""


# ── Dashboard ────────────────────────────────────────────────────────
class Dashboard:
    def __init__(self, full=False):
        self.data, self.full = Data(), full
        self.land = Landscape(self.data)
        self.land.moves = True
        self.scroll = self.height = 0
        self.edit = None
        self.cards = (None, [])
        self.shown = []
        self.names = [*sensors.GADGETS]

    @staticmethod
    def columns(w):
        count = max(1, min(4, (w - 1) // 40))
        return count, (w - 1) // count - 1

    def body(self, w):
        """All cards: each goes to the column that is the shortest so far."""
        count, size_ = self.columns(w)
        columns = [[] for _ in range(count)]
        for name in self.data.on:
            if name not in CARDS:
                continue
            try:
                lines = CARDS[name](self.data, size_ - 4)
            except (KeyError, IndexError, TypeError, ValueError, AttributeError, ZeroDivisionError):
                lines = None
            if lines:
                min(columns, key=len).extend(frame(name, lines, size_))
        height = max(map(len, columns), default=0)
        return [" " + " ".join(column[i] if i < len(column) else " " * size_ for column in columns) for i in range(height)]

    def view(self, w, h):
        self.data.on = sensors.enabled(CONF)
        sky_on = "cat" in self.data.on or "sky" in self.data.on
        if self.full:
            rows, text = self.land.lines(w, h) if h > 9 and w > 26 else ([], "")
            return [*rows, *[""] * (h - len(rows))]
        up = sensors.uptime()
        name = clean(os.uname().nodename.split(".")[0], 30)
        head = between(ink("accent", "  NOCTRA", True) + ink("muted", f"  {name}" + (f" · {t('g_uptime', span(up))}" if up else "")),
                       ink("fg_dim", NOW().strftime("%H:%M ")), w - 1)
        lines, high = [head], 0
        if sky_on and h >= 24 and w >= 40:
            high = min(max(h // 5, 10), 13)
            rows, text = self.land.lines((self.columns(w)[1] + 1) * self.columns(w)[0] - 1, high)
            lines += [" " + row for row in rows]
            lines.append("  " + ink("muted", cut(text, w - 4)))
        room = h - len(lines) - 1
        # The cat moves several times a second, the cards need to be drawn only once.
        state = (int(time.time()), w, tuple(self.data.on), EASE[0], bool(sensors.focus()[0]))
        if self.cards[0] != state:
            self.cards = (state, self.body(w))
        body = self.cards[1]
        if not body and not sky_on:
            body = ["", "  " + ink("fg_dim", cut(t("dash_empty"), w - 4))]
        self.scroll = min(max(self.scroll, 0), max(len(body) - room, 0))
        lines += body[self.scroll:self.scroll + room]
        lines += [""] * (h - 1 - len(lines))
        more = ink("accent", " 󰁅") if self.scroll + room < len(body) else ""
        lines.append("  " + ink("muted", cut(t("dash_edit" if self.edit is not None else "dash_keys"), w - 6)) + more)
        if self.edit is not None:
            self.overlay(lines, w, h)
        return lines

    def overlay(self, lines, w, h):
        size_ = min(46, w - 2)
        first = max(0, min(self.edit - (h - 6) // 2, len(self.names) - (h - 6)))
        rows = []
        for i, name in enumerate(self.names[first:first + h - 6], first):
            mark = ink("green", "●") if name in self.data.on else ink("muted", "○")
            text = f"{SIGN[name]}  {title(name)}"
            rows.append(f"{ink('accent', '▌') if i == self.edit else ' '} {mark} " + ink("fg" if i == self.edit else "fg_dim", cut(text, size_ - 10), i == self.edit))
        box = [ink("accent", "╭─ ") + ink("accent", t("menu_gadgets"), True) + ink("accent", " " + "─" * (size_ - width(t("menu_gadgets")) - 5) + "╮"),
               *(ink("accent", "│ ") + pad(row, size_ - 4) + ink("accent", " │") for row in rows), ink("accent", "╰" + "─" * (size_ - 2) + "╯")]
        left = (w - size_) // 2
        for i, row in enumerate(box):
            y = max((h - len(box)) // 2, 0) + i
            if y < h:
                # The rest of the line is empty, so that no half of a card looks out.
                lines[y] = " " * left + row

    def key(self, key):
        """False ends the dashboard."""
        global CONF
        if key == "\x03":
            return False
        if self.edit is not None:
            if key in ("\x1b", "e", "q", "\r", "\n"):
                self.edit = None
            elif key in ("\x1b[A", "\x1bOA", "k"):
                self.edit = (self.edit - 1) % len(self.names)
            elif key in ("\x1b[B", "\x1bOB", "j"):
                self.edit = (self.edit + 1) % len(self.names)
            elif key == " ":
                name = self.names[self.edit]
                if CONF.get("gadgets") == "off":
                    sensors.setting("gadgets", "on")
                sensors.switch([name], name not in self.data.on)
                CONF = sensors.settings()
                self.data.on = sensors.enabled(CONF)
            return True
        if key in ("q", "\x1b"):
            return False
        if key == "h":
            sensors.setting("gadgets_quality", "eco" if fine_wanted(self.data.get("battery")) else "high")
            CONF = sensors.settings()
        if self.full:
            if key in ("c", " "):
                self.land.cheer()
            return True
        if key == "e":
            self.edit = 0
        elif key == "c":
            self.land.cheer()
        elif key == "f":
            sensors.focus_stop() or sensors.focus_start(25)
        elif key in ("\x1b[A", "\x1bOA", "k"):
            self.scroll -= 3
        elif key in ("\x1b[B", "\x1bOB", "j"):
            self.scroll += 3
        return True

    def paint(self):
        w, h = os.get_terminal_size(sys.stdout.fileno())
        lines = self.view(w, h)[:h]
        if len(self.shown) != h or self.width != w:
            self.shown, self.width = [None] * h, w
            sys.stdout.write("\x1b[2J")
        # Only what has changed, and all of it at once.
        out = [f"\x1b[{i + 1};1H{line_}\x1b[0m\x1b[K" for i, line_ in enumerate(lines) if line_ != self.shown[i]]
        if out:
            sys.stdout.write("\x1b[?2026h" + "".join(out) + "\x1b[?2026l")
            sys.stdout.flush()
        self.shown = lines

    def run(self):
        global CONF, PALETTE
        moving = not (THEME / "still").exists()
        stdin = sys.stdin.fileno()
        before = termios.tcgetattr(stdin)
        for name in (signal.SIGTERM, signal.SIGHUP):
            signal.signal(name, lambda *_: sys.exit(0))
        self.width = 0
        self.data.start()
        try:
            tty.setcbreak(stdin)
            # Ctrl+C arrives as a key. Ctrl+Z and Ctrl+\\ would leave a shell on the wrong screen.
            quiet = termios.tcgetattr(stdin)
            quiet[3] &= ~termios.ISIG
            termios.tcsetattr(stdin, termios.TCSADRAIN, quiet)
            sys.stdout.write("\x1b[?1049h\x1b[?25l\x1b[?7l")
            typed = ask_terminal(stdin)
            begin, second = time.monotonic(), 0
            while True:
                now = time.monotonic()
                if now - second >= 1:
                    second = now
                    CONF, PALETTE = sensors.settings(), palette()
                    self.land.watch()
                # The curves grow once at the start.
                EASE[0] = 1 - (1 - min((now - begin) / 0.7, 1)) ** 3 if moving else 1.0
                keys, typed = split_keys(typed)
                for key in keys:
                    if not self.key(key):
                        return
                self.paint()
                animated = moving and (EASE[0] < 1 or "cat" in self.data.on or "sky" in self.data.on)
                # A large window takes longer to draw. Then there are fewer pictures instead of a busy processor.
                spent = time.monotonic() - now
                # Over SSH every picture has to travel, and on battery every one costs a little time.
                battery = self.data.get("battery")
                fine = fine_wanted(battery)
                slow = not fine and (os.environ.get("SSH_CONNECTION") or battery and battery[1] == "left")
                pause = (0.25 if slow else 0.05 if fine or EASE[0] < 1 else 0.12) if animated else 0.5
                if select.select([stdin], [], [], max(pause - spent, min(spent * 3, 0.25), 0.01))[0]:
                    data = os.read(stdin, 256)
                    if not data:
                        break
                    typed += data.decode("utf-8", "ignore")
        except KeyboardInterrupt:
            pass
        finally:
            sys.stdout.write("\x1b[?2026l\x1b[0m\x1b[?7h\x1b[?25h\x1b[?1049l")
            sys.stdout.flush()
            termios.tcsetattr(stdin, termios.TCSADRAIN, before)


def span(seconds):
    days, rest = divmod(int(seconds), 86400)
    return (f"{days} d " if days else "") + f"{rest // 3600}:{rest % 3600 // 60:02d} h"


# ── Commands ─────────────────────────────────────────────────────────
def dash(arguments, full=False):
    if "--once" in arguments or not (sys.stdin.isatty() and sys.stdout.isatty()):
        board = Dashboard(full)
        board.data.once(Data.EVERY)
        w = shutil.get_terminal_size((120, 40)).columns
        plain = not sys.stdout.isatty()
        for text in board.body(w):
            print(re.sub(r"\x1b\[[0-9;]*m", "", text).rstrip() if plain else text)
        return 0
    Dashboard(full).run()
    return 0


def listing(arguments):
    on = sensors.enabled(CONF)
    for name in sensors.GADGETS:
        print(f"{'●' if name in on else '○'} {name:<11} {title(name)}")
    for key in ("bar", "welcome"):
        print(f"{'●' if CONF.get('gadgets_' + key) != 'off' and CONF.get('gadgets') != 'off' else '○'} {key:<11} {t('g_' + key)}")
    return 0


def items(arguments):
    """For the picker of lib/gadgets.sh."""
    on, master = sensors.enabled(CONF), CONF.get("gadgets") != "off"
    rows = [("all", "󰐥", master)] + [(name, SIGN[name], name in on) for name in sensors.GADGETS]
    rows += [("bar", "󰕮", master and CONF.get("gadgets_bar") != "off"), ("welcome", "󰋜", master and CONF.get("gadgets_welcome") != "off")]
    quality = CONF.get("gadgets_quality", "auto")
    print(f"quality\t{ink('accent', '◆')}  {ink('accent', '󰍹')}  {t('quality_' + quality if quality in ('high', 'eco') else 'quality_auto')}")
    for name, sign, active in rows:
        print(f"{name}\t{ink('green', '●') if active else ink('muted', '○')}  {ink('accent', sign)}  {title(name)}")
    return 0


def preview(arguments):
    name = arguments[0] if arguments else ""
    w = min(int(os.environ.get("FZF_PREVIEW_COLUMNS") or 60) - 2, 64)
    text = t("own_about", str(OWN[name]["file"])) if name in OWN else t("gd_" + name)
    print("\n" + "\n".join(" " + ink("fg_dim", part) for part in ([cut(text, 400)] if w < 20 else wrap(text, w - 2))) + "\n")
    data = Data()
    # Looking at an entry must not ask anybody: what needs the network, or is a program of the user, stays silent until it is switched on.
    asks = ("github", "weather", "agenda", "status", *OWN)
    data.on = [gadget for gadget in sensors.GADGETS if gadget in sensors.enabled(CONF) or gadget not in asks]
    if name in asks and name not in data.on:
        return 0
    if name in ("all", "cat", "sky", "quality"):
        data.on = [gadget for gadget in ("cat", "sky", "weather") if gadget in data.on] if name in ("all", "quality") else [name]
        data.once(("rates", "weather"))
        if name == "sky" and data.get("weather"):
            data.on.append("weather")
        for row in Landscape(data).lines(w, 10)[0]:
            print(" " + row)
    elif name in ("bar", "welcome"):
        names, form = (BAR, short) if name == "bar" else (WELCOME, long)
        data.on = sensors.enabled(CONF)
        data.once(Data.EVERY)
        print(" " + "  ".join(line(names, data, w, form, ink)))
    elif name in CARDS:
        # A sleeping computer has nothing to compare yet, and a list of programs needs two moments.
        data.once([source for source in Data.EVERY if source in SOURCES.get(name, (name,)) or (name, source) == ("cpu", "temperature")], True)
        if name == "top":
            time.sleep(0.4)
            data.once(("top",))
        for row in frame(name, CARDS[name](data, w - 4) or [ink("fg_dim", t("g_missing"))], w):
            print(" " + row)
    return 0


def card(arguments):
    """Right side of the main menu: the landscape and what is worth knowing."""
    w = min(int(os.environ.get("FZF_PREVIEW_COLUMNS") or 60) - 4, 70)
    data = Data()
    data.once(("rates", "memory", "battery", "disk", "weather", "agenda", "git", "media"))
    if {"cat", "sky"} & set(data.on):
        rows, text = Landscape(data).lines(w, 10)
        print("\n".join("  " + row for row in rows) + "\n\n  " + ink("muted", cut(text, w)) + "\n")
    for name in WELCOME[1:]:
        for part in line([name], data, w, long, ink):
            print(f"  {part}")
    return 0


def toggle(arguments):
    name = arguments[0] if arguments else ""
    if name == "quality":
        order = ("auto", "high", "eco")
        now = CONF.get("gadgets_quality", "auto")
        sensors.setting("gadgets_quality", order[(order.index(now if now in order else "auto") + 1) % 3])
    elif name == "all":
        sensors.setting("gadgets", "on" if CONF.get("gadgets") == "off" else "off")
    elif name in ("bar", "welcome"):
        sensors.setting(f"gadgets_{name}", "on" if CONF.get(f"gadgets_{name}") == "off" else "off")
    elif name in sensors.GADGETS:
        sensors.switch([name], name not in sensors.enabled({**CONF, "gadgets": "on"}))
    else:
        return 2
    return 0


def switch(arguments):
    on, names = arguments[0] == "on", arguments[1:]
    unknown = [name for name in names if name not in sensors.GADGETS]
    if unknown:
        print(t("gadgets_unknown", clean(unknown[0], 40), " ".join(sensors.GADGETS)), file=sys.stderr)
        return 2
    sensors.switch(names, on)
    return 0


def places(arguments):
    try:
        found = sensors.places(" ".join(arguments), LANG)
    except OSError:
        return 3
    for latitude, longitude, name, region in found:
        print(f"{latitude};{longitude};{name}\t{name}  {ink('muted', region)}")
    return 0


def world(arguments):
    for name in arguments:
        try:
            if not re.fullmatch(r"[\w+/-]+", name):
                raise ValueError
            ZoneInfo(name)
        except (ValueError, OSError, KeyError):
            print(t("world_unknown", clean(name, 60)), file=sys.stderr)
            return 2
    sensors.setting("world_zones", ",".join(arguments))
    for text in card_world(None, 40) or []:
        print("  " + (text if sys.stdout.isatty() else re.sub(r"\x1b\[[0-9;]*m", "", text)))
    return 0


def focus(arguments):
    say = lambda text: print(f"  {text}")  # noqa: E731
    if arguments == ["stop"]:
        say(t("focus_stopped") if sensors.focus_stop() else t("focus_none"))
        return 0
    if arguments == ["status"]:
        running, done = sensors.focus()
        say((t("focus_left", max(1, int((running[0] - time.time()) / 60 + 0.99))) if running else t("focus_none")) + " · " + t("focus_today", done))
        return 0
    if len(arguments) > 1 or arguments and not (re.fullmatch(r"[0-9]{1,3}", arguments[0]) and 1 <= int(arguments[0]) <= 600):
        print(t("focus_usage"), file=sys.stderr)
        return 2
    minutes = int(arguments[0]) if arguments else 25
    sensors.focus_start(minutes)
    say(t("focus_started", minutes, (NOW() + datetime.timedelta(minutes=minutes)).strftime("%H:%M")))
    return 0


def todo(arguments):
    items_ = sensors.todos()
    if arguments[:1] == ["done"] and len(arguments) <= 2 and (len(arguments) == 1 or arguments[1].isdigit()):
        if len(arguments) == 1:
            print(t("todo_usage"), file=sys.stderr)
            return 2
        item = sensors.todo_done(int(arguments[1]))
        if item is None:
            print(t("todo_unknown", int(arguments[1])), file=sys.stderr)
            return 2
        print("  ✓ " + item)
    elif arguments and arguments != ["list"]:
        item = clean(" ".join(arguments))
        if not item:
            print(t("todo_usage"), file=sys.stderr)
            return 2
        sensors.todo_add(item)
        print(f"  󰄱 {len(items_) + 1} {item}")
    elif items_:
        for i, item in enumerate(items_, 1):
            print(f"  󰄱 {i:>2} {item}")
        print(f"\n  {t('todo_hint')}")
    else:
        print("  " + t("todo_none"))
    return 0


def agenda(arguments):
    what, rows = arguments[0] if arguments else "", sensors.calendars()
    if what == "add" and len(arguments) < 2 and sys.stdin.isatty():
        # Typed here, an address that opens the calendar for everybody stays out of the history of the shell.
        try:
            arguments = ["add", input(f"  {t('ag_ask')} ")]
        except EOFError:
            return 1
    if what == "add" and len(arguments) > 1:
        address = arguments[1].strip()
        if not address:
            return 1
        if re.match(r"webcals?://", address, re.I):
            address = "https://" + address.split("://", 1)[1]
        if address.lower().startswith("http://"):
            print(t("ag_unsafe"), file=sys.stderr)
            return 2
        address = "https://" + address[8:] if address.lower().startswith("https://") else os.path.abspath(os.path.expanduser(address))
        try:
            host = urllib.parse.urlsplit(address).hostname or "" if address.startswith("https://") else ""
        except ValueError:
            print(t("ag_unreadable"), file=sys.stderr)
            return 1
        name = clean(" ".join(arguments[2:]), 40) or host or Path(address).stem
        found = sensors.calendar_events(address) if not re.search(r"[\t\r\n]", address) else None
        if found is None:
            print(t("ag_unreadable"), file=sys.stderr)
            return 1
        sensors.calendars_write([row for row in rows if row[1] != address] + [["", address, clean(name, 40)]])
        # As many as the list shows.
        data = Data()
        data.value["agenda"] = {"": {"events": found}}
        print("  ✓ " + t("ag_added", clean(name, 40), len(appointments(data, sensors.AHEAD))))
        sensors.refresh("agenda")
        return 0
    if what == "remove" and len(arguments) == 2 and arguments[1].isdigit():
        place = int(arguments[1])
        if not 1 <= place <= len(rows):
            print(t("ag_unknown", place), file=sys.stderr)
            return 2
        gone = rows.pop(place - 1)
        if rows:
            sensors.calendars_write(rows)
        else:
            sensors.CALENDARS.unlink(missing_ok=True)
        (sensors.CACHE / "agenda.json").unlink(missing_ok=True)
        print("  ✓ " + t("ag_removed", gone[2]))
        return 0
    if what == "list" and len(arguments) == 1:
        for i, (_, address, name) in enumerate(rows, 1):
            # Never the whole address, it is like a password.
            print(f"  {i:>2} {name}  {urllib.parse.urlsplit(address).hostname if address.startswith('https://') else clean(address)}")
        if not rows:
            print("  " + t("ag_empty"))
        return 0
    if arguments:
        print(t("ag_usage"), file=sys.stderr)
        return 2
    if not rows:
        print("  " + t("ag_empty"))
        return 0
    data = Data()
    data.value["agenda"] = sensors.refresh("agenda")
    events, plain = appointments(data, sensors.AHEAD), not sys.stdout.isatty()
    for text in agenda_lines(events, min(shutil.get_terminal_size((80, 24)).columns - 4, 90), True) or [t("ag_none")]:
        print("  " + (re.sub(r"\x1b\[[0-9;]*m", "", text).rstrip() if plain else text))
    for part in (data.get("agenda") or {}).values():
        if not part["ok"]:
            print("  ! " + t("ag_failed", part["name"]), file=sys.stderr)
    return 0


def status_command(arguments):
    what, rows = arguments[0] if arguments else "", status.entries()
    if what == "add" and len(arguments) < 2 and sys.stdin.isatty():
        # Typed here, an address with a secret stays out of the history of the shell.
        try:
            arguments = ["add", input(f"  {t('st_ask')} ")]
        except EOFError:
            return 1
    if what == "add" and len(arguments) > 1:
        target = status.understand(arguments[1])
        if target is None or len(rows) >= status.MOST and target not in [row[1] for row in rows]:
            print(t("st_invalid", status.MOST), file=sys.stderr)
            return 2
        name = clean(" ".join(arguments[2:]), 40) or status.shown(target)
        status.entries_write([row for row in rows if row[1] != target] + [["", target, name]])
        print("  ✓ " + t("st_added", name))
    elif what == "remove" and len(arguments) == 2 and arguments[1].isdigit():
        place = int(arguments[1])
        if not 1 <= place <= len(rows):
            print(t("st_unknown", place), file=sys.stderr)
            return 2
        gone = rows.pop(place - 1)
        if rows:
            status.entries_write(rows)
        else:
            status.FILE.unlink(missing_ok=True)
            (sensors.CACHE / "status.json").unlink(missing_ok=True)
        print("  ✓ " + t("st_removed", gone[2]))
        return 0
    elif what == "list" and len(arguments) == 1:
        for i, (_, target, name) in enumerate(rows, 1):
            print(f"  {i:>2} {name}  {status.shown(target)}")
        if not rows:
            print("  " + t("st_empty"))
        return 0
    elif arguments:
        print(t("st_usage"), file=sys.stderr)
        return 2
    if not status.entries():
        print("  " + t("st_empty"))
        return 0
    # Asked here and now, even if somebody else is just asking too. Whoever asks sees the answer and needs no notification.
    key, data = sensors.KEYS["status"](), status.check()
    now = time.time()
    sensors.write(sensors.CACHE / "status.json", json.dumps({"key": key, "tried": now, "time": now, "value": data}))
    w = min(shutil.get_terminal_size((80, 24)).columns - 4, 70)
    for one in data.values():
        text = status_line(one, w)
        print("  " + (text if sys.stdout.isatty() else re.sub(r"\x1b\[[0-9;]*m", "", text)))
    # For scripts: 1 is trouble, 3 is not known.
    states = {one["state"] for one in data.values()}
    return 1 if "bad" in states else 3 if states & {"offline", "unknown"} else 0


def status_tell(name, fine):
    if CONF.get("notify") != "off":
        sensors.tell(t("st_up" if fine else "st_gone", name), "emblem-ok-symbolic" if fine else "dialog-warning-symbolic")


def speed_command(arguments):
    import speed  # Only here: the other commands should not wait for it.
    return speed.command(arguments)


def scene_command(arguments):
    import worlds
    return worlds.command(arguments)


def workspace_command(arguments):
    import rooms
    return rooms.command(arguments)


def own_new(arguments):
    name = arguments[0] if arguments else ""
    if not own.NAME.fullmatch(name) or name not in OWN and (name in sensors.GADGETS or name in Data.EVERY or name in ("all", "bar", "welcome", "quality")):
        print(t("own_name"), file=sys.stderr)
        return 2
    if own.path(name):
        print(t("own_exists", str(own.path(name))), file=sys.stderr)
        return 1
    print("  ✓ " + t("own_new", str(own.create(name)), name))
    return 0


def own_test(arguments):
    """Runs it now and shows everything, also what went wrong."""
    name = arguments[0] if arguments else ""
    file = own.path(name)
    if file is None:
        print(t("own_missing", clean(name, 40), str(own.FOLDER)), file=sys.stderr)
        return 2
    if name not in OWN:
        print(t("own_name") if own.safe(file) else t("own_rights", str(file)), file=sys.stderr)
        return 1
    code, text, errors = own.ask(own.safe(file) or file)
    data = Data()
    data.value[name] = {"ok": True, "lines": own.tidy(text)}
    w = min(shutil.get_terminal_size((80, 24)).columns - 2, 44)
    if code == 0:
        for row in frame(name, card_own(name, data, w - 4) or [ink("fg_dim", t("own_empty"))], w):
            print(" " + (row if sys.stdout.isatty() else re.sub(r"\x1b\[[0-9;]*m", "", row)))
    for part in own.tidy(errors):
        print("  " + part.replace("\t", " "), file=sys.stderr)
    if code != 0:
        print("  ✗ " + (t("own_slow", own.SECONDS) if code is None else t("own_code", code)), file=sys.stderr)
        return 1
    return 0


sensors.SLOW["status"] = (300, lambda: status.check(tell=status_tell))
# Without the addresses themselves, one may hold a secret.
sensors.KEYS["status"] = lambda: hashlib.sha256(sensors.read(status.FILE, "").encode()).hexdigest()
adopt()


def main():
    command, arguments = (sys.argv[1] if len(sys.argv) > 1 else ""), sys.argv[2:]
    if command in ("bar", "welcome"):
        room = int(arguments[0]) if arguments and arguments[0].isdigit() else 100
        if command == "bar":
            # The left half belongs to the windows.
            text = one_line(BAR, min(room // 2 + 4, 110) - 10, short, tmux_paint, "  ")
            print(text + "  " if text else "")
        else:
            print(one_line(WELCOME, room - 4, long, ink, "  "))
        return 0
    if command == "refresh" and arguments and arguments[0] in sensors.SLOW:
        sensors.refresh(arguments[0])
        return 0
    if command == "focus-wait" and arguments:
        sensors.focus_wait(float(arguments[0]), t("focus_done"))
        return 0
    if command == "place":
        sensors.setting("weather_place", arguments[0] if arguments else "")
        sensors.forget_weather()
        return 0
    commands = {"dash": dash, "cat": lambda a: dash(a, True), "list": listing, "items": items, "preview": preview, "card": card, "toggle": toggle,
                "switch": switch, "places": places, "world": world, "focus": focus, "todo": todo, "agenda": agenda,
                "status": status_command, "new": own_new, "test": own_test, "speed": speed_command, "scene": scene_command, "workspace": workspace_command}
    if command not in commands:
        print(__doc__, file=sys.stderr)
        return 2
    return commands[command](arguments)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except BrokenPipeError:
        sys.stdout = open(os.devnull, "w")
        sys.exit(1)
    except KeyboardInterrupt:
        sys.exit(130)
