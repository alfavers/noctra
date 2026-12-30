"""Where the gadgets get their values from. Standard library only, Python 3.9+, Linux and macOS.

Rules:
- Nothing here needs root, and nothing leaves the computer except by the gadgets that say so: weather, github, status
  and agenda with a calendar on the internet.
- Everything a program or a server answers is untrusted text: clean() removes what could control the terminal.
- A sensor that does not exist returns None, then its gadget is not shown.
"""
import ctypes
import datetime
import functools
import hashlib
import http.client
import json
import os
import re
import shutil
import ssl
import subprocess
import sys
import threading
import time
import unicodedata
import urllib.parse
import urllib.request
from pathlib import Path

import agenda

HOME = Path(__file__).resolve().parent.parent
MAC = sys.platform == "darwin"


def _folder(variable, default):
    return Path(os.environ.get(variable) or Path.home() / default) / "noctra"


CONFIG = _folder("XDG_CONFIG_HOME", ".config")
STATE = _folder("XDG_STATE_HOME", ".local/state")
CACHE = _folder("XDG_CACHE_HOME", ".cache") / "gadgets"
SETTINGS = CONFIG / "settings.conf"

# Names in the order of the dashboard. The second value: on without a choice of the user.
GADGETS = {"cat": True, "sky": True, "clock": True, "weather": True, "agenda": True, "cpu": True, "memory": True, "network": True, "gpu": True, "battery": True,
           "disk": True, "focus": True, "todo": True, "media": True, "git": True, "calendar": True, "top": True,
           "containers": True, "world": True, "github": False, "status": True}


# ── Files and programs ───────────────────────────────────────────────
def clean(text, limit=200):
    """One line without control characters, also none that change the direction of the text."""
    return "".join(c for c in str(text)[:limit * 2] if unicodedata.category(c) not in ("Cc", "Cf", "Zl", "Zp", "Cs"))[:limit].strip()


def read(path, default=None):
    try:
        return Path(path).read_text("utf-8", "replace")
    except (OSError, ValueError):
        return default


def number(path):
    try:
        return int(read(path, "").strip())
    except ValueError:
        return None


def write(path, text):
    """In one step, because others read these files at any moment."""
    # Behind a link lies the file of the user, for example in a folder with dotfiles. The link stays.
    path = Path(os.path.realpath(path))
    path.parent.mkdir(parents=True, exist_ok=True)
    part = path.with_name(f".{path.name}.{os.getpid()}")
    try:
        # Only for the user, like everything Noctra stores: the town and the tasks are nobody else's business.
        part.touch(0o600)
        part.write_bytes(text.encode("utf-8", "surrogateescape"))
        part.replace(path)
    finally:
        part.unlink(missing_ok=True)


def load(path, default):
    try:
        value = json.loads(Path(path).read_text("utf-8"))
        return value if isinstance(value, type(default)) else default
    except (OSError, ValueError):
        return default


def run(*command, timeout=5, env=None):
    """The output of a program, or None if it is missing, fails or takes too long."""
    try:
        done = subprocess.run(command, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                              timeout=timeout, env={**os.environ, "LC_ALL": "C", **(env or {})})
    except (OSError, subprocess.SubprocessError):
        return None
    return done.stdout.decode("utf-8", "replace") if done.returncode == 0 else None


# ── Settings ─────────────────────────────────────────────────────────
def settings():
    return dict(re.findall(r"^(\w[\w-]*)=(.*)$", read(SETTINGS, ""), re.M))


def setting(key, value):
    lines = [line for line in read(SETTINGS, "").splitlines() if not line.startswith(f"{key}=")]
    write(SETTINGS, "\n".join([*lines, f"{key}={value}"]) + "\n")


def _choices(conf):
    """What the user has changed, for example "+github,-cpu". New gadgets of later versions keep their own default."""
    found = re.findall(r"([+-])(\w+)", conf.get("gadgets_set", ""))
    return {name: sign == "+" for sign, name in found if name in GADGETS}


def enabled(conf=None):
    conf = settings() if conf is None else conf
    if conf.get("gadgets") == "off":
        return []
    chosen = _choices(conf)
    return [name for name, default in GADGETS.items() if chosen.get(name, default)]


def switch(names, on):
    # A name that is not known right now may be a program of the user that is only away for a moment.
    chosen = {name: sign == "+" for sign, name in re.findall(r"([+-])(\w+)", settings().get("gadgets_set", ""))}
    chosen.update((name, on) for name in names)
    setting("gadgets_set", ",".join(("+" if on else "-") + name for name, on in chosen.items() if GADGETS.get(name) != on))


# ── Values that take a moment ────────────────────────────────────────
LIMIT = 60


def cached(name, seconds, wait):
    """The stored value of a slow source. If it is too old, wait for a new one or let another process fetch it."""
    file = CACHE / f"{name}.json"
    entry = load(file, {})
    now = time.time()
    tried = _float(entry.get("tried"))
    if not 0 <= now - tried < seconds or entry.get("key") != _key(name):
        if wait:
            return refresh(name)
        _background("refresh", name)
    return _still_good(name, entry, now)


def _still_good(name, entry, now):
    # An old temperature is wrong, an old number of commits is not. Without a connection the last one stays for a while.
    if entry.get("key") != _key(name) or now - _float(entry.get("time")) > (3 * 3600 if name == "weather" else 86400):
        return None
    return entry.get("value")


def _key(name):
    if name == "agenda":
        # Without the addresses themselves: they open the calendar for everybody who knows them.
        return hashlib.sha256(read(CALENDARS, "").encode()).hexdigest()
    if name in KEYS:
        return KEYS[name]()
    return settings().get("weather_place", "") if name == "weather" else ""


def refresh(name):
    """Fetches one slow source. Two at the same time would only do the same work twice."""
    file, lock = CACHE / f"{name}.json", CACHE / f"{name}.lock"
    CACHE.mkdir(parents=True, exist_ok=True)
    try:
        # Left behind after a crash. No source takes longer than LIMIT.
        if time.time() - lock.stat().st_mtime > 2 * LIMIT:
            lock.unlink(missing_ok=True)
    except OSError:
        pass
    try:
        os.close(os.open(lock, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600))
    except OSError:
        return _still_good(name, load(file, {}), time.time())
    try:
        key, entry = _key(name), load(file, {})
        value = SLOW[name][1]()
        if entry.get("key") != key:
            entry = {}
        entry.update(key=key, tried=time.time())
        # A failure keeps the last value and is not repeated at once.
        if value is None and name == "weather":
            entry["tried"] -= SLOW[name][0] - 120
        else:
            entry.update(time=time.time(), value=value)
        write(file, json.dumps(entry))
        return _still_good(name, entry, time.time())
    finally:
        lock.unlink(missing_ok=True)


def _background(*arguments):
    subprocess.Popen([sys.executable, str(HOME / "gadgets" / "noctra_gadgets.py"), *arguments], stdin=subprocess.DEVNULL,
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


# ── Processor, memory, network ───────────────────────────────────────
class _Mac:
    """The few numbers for which macOS has no fast program."""
    lib = None

    @classmethod
    def load(cls):
        if cls.lib is None:
            cls.lib = ctypes.CDLL("/usr/lib/libSystem.dylib")
            cls.lib.mach_host_self.restype = ctypes.c_uint
        return cls.lib

    @classmethod
    def ticks(cls):
        lib = cls.load()
        cores, count, info = ctypes.c_uint(), ctypes.c_uint(), ctypes.POINTER(ctypes.c_uint)()
        if lib.host_processor_info(lib.mach_host_self(), 2, ctypes.byref(cores), ctypes.byref(info), ctypes.byref(count)):
            return None
        try:
            values = info[:cores.value * 4]
        finally:
            task = ctypes.c_uint.in_dll(lib, "mach_task_self_")
            lib.vm_deallocate(task, ctypes.cast(info, ctypes.c_void_p), ctypes.c_size_t(count.value * 4))
        # user, system, idle, nice
        return [[u + s + n, u + s + n + i] for u, s, i, n in zip(*[iter(values)] * 4)]


def cpu_ticks():
    """[busy, total] for the whole processor and then for every core."""
    if MAC:
        cores = _Mac.ticks()
        return cores and [[sum(c[0] for c in cores), sum(c[1] for c in cores)], *cores]
    result = []
    for line in read("/proc/stat", "").splitlines():
        if not line.startswith("cpu"):
            break
        values = [int(v) for v in line.split()[1:9]]
        result.append([sum(values) - values[3] - values[4], sum(values)])
    return result or None


def net_bytes():
    """[received, sent] of the real network cards. Bridges and tunnels would count the same bytes again."""
    if MAC:
        rows = [line.split() for line in (run("/usr/sbin/netstat", "-ibn") or "").splitlines() if "<Link#" in line]
        rows = [row for row in rows if row[0].startswith("en") and len(row) >= 10]
        got, sent = sum(int(row[-5]) for row in rows), sum(int(row[-2]) for row in rows)
        # Some versions of macOS count nothing that is received. Then the honest answer is: not known.
        return [got if got or not sent else None, sent] if rows else None
    cards = {}
    for line in read("/proc/net/dev", "").splitlines()[2:]:
        name, _, values = line.partition(":")
        if name.strip() != "lo" and len(values.split()) >= 9:
            cards[name.strip()] = (int(values.split()[0]), int(values.split()[8]))
    real = {name: v for name, v in cards.items() if os.path.exists(f"/sys/class/net/{name}/device")} or cards
    return [sum(v[0] for v in real.values()), sum(v[1] for v in real.values())] if real else None


class Rates:
    """Load and speed are the difference between two moments. Short runs keep the last moment in a file."""
    LENGTH = 240

    def __init__(self, stored=True):
        self.file = CACHE / "rates.json" if stored else None
        old = load(CACHE / "rates.json", {})
        fresh = 0 <= time.time() - _float(old.get("time")) < 60
        self.last = old if fresh and isinstance(old.get("ticks"), list) else None
        history = old.get("history") if fresh else None
        self.history = {key: [_float(v) for v in (history or {}).get(key, [])][-self.LENGTH:] for key in ("cpu", "rx", "tx")}
        self.cpu = self.net = None
        self.cores = []

    def update(self):
        if self.last is None or time.time() - self.last["time"] < 0.2:
            self.last = {"time": time.time(), "ticks": cpu_ticks(), "net": net_bytes()}
            time.sleep(0.25)
        now = {"time": time.time(), "ticks": cpu_ticks(), "net": net_bytes()}
        try:
            self._compare(self.last, now)
        except (TypeError, IndexError, ValueError):
            pass  # The file was broken or comes from another version. It is written anew now.
        self.last = now
        if self.file:
            write(self.file, json.dumps({**now, "history": self.history}))

    def _compare(self, a, b):
        self.cpu, self.cores, self.net = None, [], None
        if a["ticks"] and b["ticks"] and len(a["ticks"]) == len(b["ticks"]):
            loads = [min(max((y[0] - x[0]) / max(y[1] - x[1], 1), 0.0), 1.0) for x, y in zip(a["ticks"], b["ticks"])]
            self.cpu, self.cores = loads[0], loads[1:]
            self._keep("cpu", self.cpu)
        if a["net"] and b["net"]:
            seconds = max(b["time"] - a["time"], 0.1)
            self.net = [None if x is None or y is None else max(y - x, 0) / seconds for x, y in zip(a["net"], b["net"])]
            self._keep("rx", self.net[0] or 0)
            self._keep("tx", self.net[1])

    def _keep(self, key, value):
        self.history[key] = [*self.history[key], round(value, 4)][-self.LENGTH:]


def _float(value):
    return float(value) if isinstance(value, (int, float)) else 0.0


def memory():
    """Bytes: used, total, swap used, swap total. Used is what programs hold, without the cache for files."""
    if MAC:
        total = int((run("/usr/sbin/sysctl", "-n", "hw.memsize") or "0").strip() or 0)
        text = run("/usr/bin/vm_stat") or ""
        page = int((re.search(r"page size of (\d+)", text) or [0, 4096])[1])
        pages = {key.strip('" ').lower(): int(value) for key, value in re.findall(r"^(.+?):\s+(\d+)\.", text, re.M)}
        used = (pages.get("anonymous pages", 0) - pages.get("pages purgeable", 0) + pages.get("pages wired down", 0)
                + pages.get("pages occupied by compressor", 0)) * page
        swap = [float(v) * 2 ** 20 for v in re.findall(r"= ([\d.]+)M", run("/usr/sbin/sysctl", "-n", "vm.swapusage") or "")]
        return [used, total, *([swap[1], swap[0]] if len(swap) == 3 else [0, 0])] if total and used > 0 else None
    info = {key: int(value) * 1024 for key, value in re.findall(r"^(\w+):\s+(\d+)", read("/proc/meminfo", ""), re.M)}
    if "MemTotal" not in info:
        return None
    free = info.get("MemAvailable", info.get("MemFree", 0))
    return [info["MemTotal"] - free, info["MemTotal"], info.get("SwapTotal", 0) - info.get("SwapFree", 0), info.get("SwapTotal", 0)]


def temperature():
    """Of the processor, in degrees Celsius. macOS tells it only to root."""
    for folder in sorted(Path("/sys/class/hwmon").glob("hwmon*")) if not MAC else []:
        if read(folder / "name", "").strip() in ("coretemp", "k10temp", "zenpower", "cpu_thermal"):
            value = number(folder / "temp1_input")
            if value and 0 < value < 150_000:
                return value / 1000
    return None


def uptime():
    if MAC:
        found = re.search(r"sec = (\d+)", run("/usr/sbin/sysctl", "-n", "kern.boottime") or "")
        return time.time() - int(found[1]) if found else None
    try:
        return float(read("/proc/uptime", "").split()[0])
    except (IndexError, ValueError):
        return None


def load_average():
    try:
        return os.getloadavg()
    except OSError:
        return None


# ── Other hardware ───────────────────────────────────────────────────
def battery():
    """Percent, state (charging, full, left) and the hours that remain, if they are known."""
    if MAC:
        found = re.search(r"(\d+)%; ([\w ]+);(?: (\d+):(\d+))?", run("/usr/bin/pmset", "-g", "batt") or "")
        if not found:
            return None
        state = {"charging": "charging", "discharging": "left"}.get(found[2], "full")
        hours = int(found[3]) + int(found[4]) / 60 if found[3] else 0
        return [int(found[1]), state, hours or None]
    for folder in sorted(Path("/sys/class/power_supply").glob("*")):
        # A mouse has a battery as well.
        if read(folder / "type", "").strip() != "Battery" or read(folder / "scope", "").strip() == "Device":
            continue
        percent = number(folder / "capacity")
        if percent is None:
            continue
        state = {"Charging": "charging", "Discharging": "left"}.get(read(folder / "status", "").strip(), "full")
        kind = "energy" if number(folder / "energy_now") is not None else "charge"
        now, full = number(folder / f"{kind}_now"), number(folder / f"{kind}_full")
        speed = abs(number(folder / ("power_now" if kind == "energy" else "current_now")) or 0)
        hours = None
        if now and full and speed and state != "full":
            hours = (now if state == "left" else max(full - now, 0)) / speed
        return [min(max(percent, 0), 100), state, hours if hours and hours < 48 else None]
    return None


def gpu():
    """Load, name, used and total memory. A sleeping graphics card is left asleep: asking would cost battery."""
    if MAC:
        found = re.search(r'"Device Utilization %"=(\d+)', run("/usr/sbin/ioreg", "-r", "-d", "1", "-w", "0", "-c", "IOAccelerator") or "")
        return [int(found[1]) / 100, "GPU", None, None] if found else None
    for device in sorted(Path("/sys/class/drm").glob("card[0-9]/device")):
        percent = number(device / "gpu_busy_percent")
        if percent is not None and read(device / "power/runtime_status", "active").strip() == "active":
            return [min(percent, 100) / 100, "AMD", number(device / "mem_info_vram_used"), number(device / "mem_info_vram_total")]
    awake = any(read(device / "vendor", "").strip() == "0x10de" and read(device / "power/runtime_status", "").strip() == "active"
                for device in Path("/sys/class/drm").glob("card[0-9]/device"))
    if (awake or os.path.exists("/usr/lib/wsl/lib/nvidia-smi")) and shutil.which("nvidia-smi"):
        line = run("nvidia-smi", "--query-gpu=utilization.gpu,name,memory.used,memory.total", "--format=csv,noheader,nounits") or ""
        part = [p.strip() for p in line.split("\n")[0].split(",")]
        if len(part) == 4 and part[0].isdigit():
            memory_ = [int(p) * 2 ** 20 if p.isdigit() else None for p in part[2:]]
            return [min(int(part[0]), 100) / 100, clean(part[1].replace("NVIDIA ", "").replace("GeForce ", ""), 30), *memory_]
    return None


def disks():
    """[name, used, total] of the system and, if it is another one, of the home folder."""
    result, seen = [], set()
    for name, path in (("/", "/System/Volumes/Data" if MAC else "/"), ("~", str(Path.home()))):
        try:
            usage, device = shutil.disk_usage(path), os.stat(path).st_dev
        except OSError:
            continue
        # Two volumes of one btrfs share their space.
        if device not in seen and (usage.total, usage.free) not in seen:
            result.append([name, usage.total - usage.free, usage.total, usage.free])
        seen.update((device, (usage.total, usage.free)))
    return result or None


class Processes:
    """What works hardest right now."""
    def __init__(self):
        self.last, self.time = {}, 0

    def top(self, count=6):
        if MAC:
            rows = [line.split(None, 2) for line in (run("/bin/ps", "-Aceo", "pcpu,rss,comm") or "").splitlines()[1:]]
            rows = [[_number(r[0]), int(r[1]) * 1024, clean(r[2], 40)] for r in rows if len(r) == 3 and r[1].isdigit()]
            return sorted(rows, reverse=True)[:count]
        now, current, rows = time.monotonic(), {}, []
        page, tick = os.sysconf("SC_PAGE_SIZE"), os.sysconf("SC_CLK_TCK")
        for entry in os.listdir("/proc"):
            if not entry.isdigit():
                continue
            text = read(f"/proc/{entry}/stat", "")
            # The name can hold spaces and brackets itself.
            name, _, rest = text.partition("(")[2].rpartition(")")
            rest = rest.split()
            if len(rest) < 22:
                continue
            used = int(rest[11]) + int(rest[12])
            current[entry, rest[19]] = used
            before = self.last.get((entry, rest[19]))
            load_ = (used - before) / tick / max(now - self.time, 0.1) * 100 if before is not None else 0.0
            rows.append([load_, int(rest[21]) * page, clean(name, 40)])
        self.last, self.time = current, now
        return sorted(rows, reverse=True)[:count]


def _number(text):
    try:
        return float(text.replace(",", "."))
    except ValueError:
        return 0.0


def media():
    """State, title, artist, position and length in seconds of the running player. Linux with systemd."""
    if MAC or not shutil.which("busctl"):
        return None
    try:
        names = [n["name"] for n in json.loads(run("busctl", "--user", "--json=short", "list", timeout=2) or "[]")
                 if str(n.get("name", "")).startswith("org.mpris.MediaPlayer2.")]
    except (ValueError, TypeError, KeyError):
        return None
    best = None
    for name in names[:6]:
        lines = (run("busctl", "--user", "--json=short", "get-property", name, "/org/mpris/MediaPlayer2",
                     "org.mpris.MediaPlayer2.Player", "PlaybackStatus", "Metadata", "Position", timeout=2) or "").splitlines()
        try:
            state, data, position = (json.loads(line)["data"] for line in lines)
            data = {key: value["data"] for key, value in data.items()}
            artist = data.get("xesam:artist") or ""
            song = [state == "Playing", clean(data.get("xesam:title") or "", 80),
                    clean(", ".join(map(str, artist)) if isinstance(artist, list) else artist, 60),
                    _float(position) / 1e6, _float(data.get("mpris:length")) / 1e6]
        except (ValueError, KeyError, TypeError, AttributeError):
            continue
        if song[1] and state in ("Playing", "Paused") and (best is None or song[0] and not best[0]):
            best = song
    return best


# ── Slow sources ─────────────────────────────────────────────────────
WEATHER = "https://api.open-meteo.com/v1/forecast?"
PLACES = "https://geocoding-api.open-meteo.com/v1/search?"


@functools.lru_cache(None)
def trusted():
    """Whom to believe on the internet. A Python that does not come from Apple misses some of the roots that macOS knows."""
    context = ssl.create_default_context()
    if MAC:
        # The public roots of the system, not the keychain of the user.
        roots = run("/usr/bin/security", "find-certificate", "-a", "-p", "/System/Library/Keychains/SystemRootCertificates.keychain")
        try:
            context.load_verify_locations(cadata=roots or "")
        except (ssl.SSLError, ValueError):
            pass
    return context


def _get(address):
    request = urllib.request.Request(address, headers={"User-Agent": "noctra"})
    with urllib.request.urlopen(request, timeout=8, context=trusted()) as answer:
        return json.loads(answer.read(1_000_000))


def places(name, language):
    """Towns with this name. Raises OSError without a connection."""
    try:
        found = _get(PLACES + urllib.parse.urlencode({"name": name, "count": 8, "language": language}))
        return [[round(float(p["latitude"]), 2), round(float(p["longitude"]), 2), clean(p["name"], 40),
                 clean(", ".join(str(p[k]) for k in ("admin1", "country") if p.get(k)), 60)] for p in found.get("results", [])]
    except (ValueError, KeyError, TypeError, AttributeError) as error:
        raise OSError("unexpected answer") from error


def _place(conf=None):
    part = (settings() if conf is None else conf).get("weather_place", "").split(";", 2)
    try:
        latitude, longitude = float(part[0]), float(part[1])
        return (latitude, longitude, clean(part[2], 40)) if abs(latitude) <= 90 and abs(longitude) <= 180 else None
    except (IndexError, ValueError):
        return None


def _weather():
    place = _place()
    if place is None:
        return None
    query = {"latitude": place[0], "longitude": place[1], "timezone": "auto", "forecast_days": 5,
             "current": "temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day",
             "hourly": "temperature_2m,precipitation_probability",
             "daily": "weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset"}
    try:
        data = _get(WEATHER + urllib.parse.urlencode(query))
        now, hourly, daily = data["current"], data["hourly"], data["daily"]
        start = next((i for i, hour in enumerate(hourly["time"]) if hour[:13] >= now["time"][:13]), 0)
        return {"place": place[2], "temperature": float(now["temperature_2m"]), "feels": float(now["apparent_temperature"]),
                "humidity": int(now["relative_humidity_2m"]), "wind": float(now["wind_speed_10m"]),
                "code": int(now["weather_code"]), "day": bool(now["is_day"]),
                "hours": [_float(v) for v in hourly["temperature_2m"][start:start + 24]],
                "rain": [_float(v) for v in hourly["precipitation_probability"][start:start + 24]],
                "sun": [clean(daily["sunrise"][0][-5:], 5), clean(daily["sunset"][0][-5:], 5)],
                "days": [[datetime.date.fromisoformat(d).weekday(), int(c), float(high), float(low)] for d, c, high, low in
                         zip(daily["time"], daily["weather_code"], daily["temperature_2m_max"], daily["temperature_2m_min"])]}
    except (OSError, ValueError, KeyError, IndexError, TypeError, AttributeError):
        return None


def _git():
    """Own commits per day in all projects, from the last half year. A project may be hostile: see project_log."""
    end = time.monotonic() + LIMIT - 20
    folders = (run(str(HOME / "bin/noctra"), "_projects", timeout=20) or "").splitlines()[:80]
    since = datetime.date.today() - datetime.timedelta(days=190)
    safe = {"GIT_NO_LAZY_FETCH": "1", "GIT_ALLOW_PROTOCOL": "none", "GIT_TERMINAL_PROMPT": "0"}
    days = {}
    for folder in folders:
        if time.monotonic() > end:
            break
        mail = (run("git", "-C", folder, "config", "user.email", env=safe) or "").strip()
        if not mail:
            continue
        text = run("git", "-C", folder, "-c", "log.showSignature=false", "log", "--branches", "--no-merges", "--fixed-strings",
                   f"--author=<{mail}>", f"--since={since}", "--format=%H %as", timeout=10, env=safe)
        for line in (text or "").splitlines():
            commit, _, day = line.partition(" ")
            # The same commit in a second folder counts once.
            days[commit] = day
    count = {}
    for day in days.values():
        count[day] = count.get(day, 0) + 1
    return count


def _containers():
    for program in ("podman", "docker"):
        text = shutil.which(program) and run(program, "ps", "--format", "{{.Names}}\t{{.Image}}\t{{.Status}}", timeout=6)
        if text:
            return [[clean(p, 60) for p in line.split("\t")] for line in text.splitlines() if line.count("\t") == 2][:12]
    return []


def _github():
    result = {}
    for key, choice in (("review", "--review-requested=@me"), ("mine", "--author=@me")):
        text = run("gh", "search", "prs", choice, "--state=open", "--limit=20", "--json=number,title,repository", timeout=15)
        try:
            result[key] = [[int(p["number"]), clean(p["title"], 80), clean(p["repository"]["name"], 40)] for p in json.loads(text or "")]
        except (ValueError, KeyError, TypeError):
            return None
    return result


# ── Appointments ─────────────────────────────────────────────────────
CALENDARS = CONFIG / "calendars.txt"
AHEAD = 14  # days
BIGGEST = 5_000_000


class _OnlySafe(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, request, file, code, message, headers, address):
        if not address.lower().startswith("https://"):
            raise OSError("the calendar leads to a connection without encryption")
        return super().redirect_request(request, file, code, message, headers, address)


def calendars():
    """[id, address, name] of each calendar. The id is no secret, the address may be one."""
    result = []
    for line in read(CALENDARS, "").splitlines():
        address, _, name = line.partition("\t")
        if address.strip():
            result.append([hashlib.sha256(address.encode()).hexdigest()[:12], address.strip(), clean(name, 40)])
    return result


def calendars_write(rows):
    write(CALENDARS, "".join(f"{address}\t{name}\n" for _, address, name in rows))


def calendar_read(address, end):
    """The text of a calendar: a file, a folder with files or an address on the internet. Raises OSError."""
    if not address.startswith("https://"):
        path = Path(address)
        files = sorted(path.glob("*.ics"))[:5000] if path.is_dir() else [path]
        if not files or any(not file.is_file() for file in files) or sum(file.stat().st_size for file in files) > BIGGEST:
            raise OSError("not readable")
        return "\n".join(file.read_text("utf-8", "replace") for file in files)
    # A server may send a letter every few seconds. The limit of a connection does not see that, so somebody else looks at the clock.
    result = []
    worker = threading.Thread(target=_download, args=(address, end, result), daemon=True)
    worker.start()
    worker.join(max(end - time.monotonic(), 0))
    if not result:
        raise OSError("no answer")
    return result[0].decode("utf-8", "replace")


def _download(address, end, result):
    try:
        opener = urllib.request.build_opener(_OnlySafe, urllib.request.HTTPSHandler(context=trusted()))
        data = bytearray()
        with opener.open(urllib.request.Request(address, headers={"User-Agent": "noctra"}), timeout=8) as answer:
            while len(data) <= BIGGEST and time.monotonic() < end:
                part = answer.read1(65536)
                if not part:
                    # A connection that broke off must not replace the appointments with half of them.
                    if b"END:VCALENDAR" in data[-200:].upper():
                        result.append(bytes(data))
                    return
                data += part
    except (OSError, ValueError, http.client.HTTPException):
        return


def calendar_events(address, seconds=20):
    """Appointments of one calendar, or None if it cannot be read."""
    now, end = time.time(), time.monotonic() + seconds
    try:
        text = calendar_read(address, end)
        if "BEGIN:VCALENDAR" not in text[:5000].upper():
            return None
        found = agenda.events(text, now - 86400, now + AHEAD * 86400, max(end - time.monotonic(), 1))
    except (OSError, ValueError, RecursionError, http.client.HTTPException):
        return None
    return [[at, stop, day, clean(title, 100), clean(place, 100)] for at, stop, day, title, place in found[:300]]


def _agenda():
    """All calendars. One that cannot be reached keeps what it had, for up to three days."""
    rows = calendars()[:10]
    if not rows:
        return None
    old = load(CACHE / "agenda.json", {}).get("value")
    old = old if isinstance(old, dict) else {}
    end, now, result = time.monotonic() + LIMIT - 15, time.time(), {}
    for place, address, name in rows:
        left = end - time.monotonic()
        found = calendar_events(address, min(left, 20)) if left > 2 else None
        before = old.get(place)
        if found is not None:
            result[place] = {"time": now, "ok": True, "name": name, "events": found}
        elif isinstance(before, dict) and now - _float(before.get("time")) < 3 * 86400:
            result[place] = {**before, "ok": False, "name": name}
        else:
            result[place] = {"time": 0, "ok": False, "name": name, "events": []}
    return result


# Seconds between two calls, and the call.
SLOW = {"agenda": (900, _agenda), "weather": (1800, _weather), "git": (600, _git), "containers": (20, _containers), "github": (600, _github)}
# What a stored value belongs to. If it has changed, the value is of no use any more.
KEYS = {}


# ── Focus timer and tasks ────────────────────────────────────────────
FOCUS, TODO = STATE / "focus.json", CONFIG / "todo.txt"


def focus():
    """End and length of the running session, or None, and how many are done today."""
    state = load(FOCUS, {})
    end, minutes = _float(state.get("end")), _float(state.get("minutes"))
    done = state.get("done")
    today = done.get(str(datetime.date.today()), 0) if isinstance(done, dict) else 0
    return [end, minutes] if end > time.time() and minutes > 0 else None, today if isinstance(today, int) else 0


def focus_start(minutes):
    state = load(FOCUS, {})
    end = round(time.time() + minutes * 60, 3)
    write(FOCUS, json.dumps({**state, "end": end, "minutes": minutes}))
    _background("focus-wait", str(end))


def focus_stop():
    running = focus()[0]
    if running:
        write(FOCUS, json.dumps({**load(FOCUS, {}), "end": 0}))
    return running is not None


def focus_wait(end, message):
    """Runs in the background until the session ends. A session that was stopped or replaced stays silent."""
    # A computer that was asleep wakes up late: the clock on the wall counts.
    while time.time() < end:
        time.sleep(min(max(end - time.time(), 0.05), 20))
        if load(FOCUS, {}).get("end") != end:
            return
    state, today = load(FOCUS, {}), str(datetime.date.today())
    done = state.get("done")
    count = done.get(today, 0) if isinstance(done, dict) else 0
    write(FOCUS, json.dumps({"end": 0, "minutes": state.get("minutes"), "done": {today: count + 1}}))
    tell(message, "alarm-symbolic")


def tell(message, icon):
    """A notification of the desktop."""
    if MAC:
        run("/usr/bin/osascript", "-e", "on run {a}", "-e", 'display notification a with title "Noctra" sound name "Glass"', "-e", "end run", message)
    elif shutil.which("notify-send"):
        run("notify-send", "--app-name=Noctra", f"--icon={icon}", "--", "Noctra", message)


def todos():
    return [text for text in (clean(line) for line in _todo_raw().splitlines()) if text]


def _todo_raw():
    """Exactly as it is, also with bytes that are no text and with the line ends of Windows."""
    try:
        return TODO.read_bytes().decode("utf-8", "surrogateescape")
    except OSError:
        return ""


def todo_add(text):
    before = _todo_raw()
    write(TODO, before + ("\n" if before and not before.endswith("\n") else "") + text + "\n")


def todo_done(place):
    """Takes out this one line. The file belongs to the user, the others stay as they are."""
    lines, count = _todo_raw().splitlines(True), 0
    for i, line in enumerate(lines):
        count += bool(clean(line))
        if clean(line) and count == place:
            write(TODO, "".join(lines[:i] + lines[i + 1:]))
            return clean(line)
    return None


def forget_weather():
    (CACHE / "weather.json").unlink(missing_ok=True)
