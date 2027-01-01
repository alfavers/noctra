"""`noctra speed`: how fast the internet connection is, and how long it takes to answer while it is busy.

The other side is the public speed test of Cloudflare. It is asked only when the user starts this command.
"""
import fcntl
import http.client
import json
import math
import os
import re
import shutil
import signal
import socket
import statistics
import struct
import sys
import termios
import threading
import time
import urllib.parse

import noctra_gadgets as look
import sensors
from noctra_gadgets import between, big, graph, ink, num, pad, t, width

SERVER = "https://speed.cloudflare.com"
SECONDS = 8  # For each direction
MOST = 4_000_000_000  # Bytes for each direction
ENOUGH = 4, 200_000_000  # After so many seconds and bytes the speed is known. The service limits how much one address may ask for.
REQUEST = 100_000_000  # Few large requests instead of many small ones
WARM = 2.0  # A connection needs this long to reach its speed
STREAMS = 6
STEP = 0.1  # Between two measurements
PIECE = 16384
PATIENCE = 15  # For all the first answers together
KEEP = 500  # Results
FILE = sensors.STATE / "speed.json"
# How much longer an answer takes under load, in milliseconds.
GRADES = ((5, "A+"), (30, "A"), (60, "B"), (200, "C"), (400, "D"))
COLORS = {"A+": "green", "A": "green", "B": "yellow", "C": "orange", "D": "red", "F": "red"}


class Failed(Exception):
    """A message for the user."""


ROAD = {}  # The address that answered first. The others are not tried again.


def connect(address, timeout=None, source=None):
    """An address that does not answer, such as a broken IPv6, costs three seconds and only once."""
    problem = None
    for family, kind, protocol, _, place in ROAD.get(address) or socket.getaddrinfo(*address, type=socket.SOCK_STREAM):
        link = socket.socket(family, kind, protocol)
        try:
            link.settimeout(3)
            link.connect(place)
            link.settimeout(8)
            ROAD[address] = [(family, kind, protocol, "", place)]
            return link
        except OSError as error:
            problem = error
            link.close()
    raise problem or OSError(t("speed_nothing"))


class Line:
    """One connection that stays open."""

    def __init__(self, server):
        where = urllib.parse.urlsplit(server)
        secure = where.scheme == "https"
        self.link = (http.client.HTTPSConnection(where.hostname, where.port, timeout=8, context=sensors.trusted()) if secure
                     else http.client.HTTPConnection(where.hostname, where.port, timeout=8))
        self.link._create_connection = connect
        self.ended = False

    def cut(self):
        """Ends it from outside, also while somebody waits for an answer."""
        self.ended = True
        try:
            self.link.sock.shutdown(socket.SHUT_RDWR)
        except (OSError, AttributeError):
            pass

    def waiting(self):
        """Bytes that the system has taken but the other side has not confirmed."""
        try:
            if sensors.MAC:
                return self.link.sock.getsockopt(socket.SOL_SOCKET, 0x1024)  # SO_NWRITE
            return struct.unpack("i", fcntl.ioctl(self.link.sock.fileno(), termios.TIOCOUTQ, b"\0" * 4))[0]
        except (OSError, AttributeError, ValueError):
            return 0

    def ask(self, method, path, body=None, size=None):
        if self.ended:
            # Otherwise the next question would open a new connection that nobody watches.
            raise TimeoutError("timed out")
        headers = {"User-Agent": "noctra", "Accept-Encoding": "identity"}
        if size is not None:
            headers.update({"Content-Length": str(size), "Content-Type": "application/octet-stream"})
        self.link.request(method, path, body=body, headers=headers)
        answer = self.link.getresponse()
        if answer.status != 200:
            wait = answer.headers.get("Retry-After", "")
            if re.fullmatch(r"[0-9]{1,6}", wait, re.A) and int(wait) > 60:
                raise Failed(t("speed_refused_for", answer.status, math.ceil(int(wait) / 60)))
            raise Failed(t("speed_refused", answer.status))
        return answer

    def ping(self):
        """Milliseconds until the answer. What the server needed for itself does not count."""
        start = time.perf_counter()
        answer = self.ask("GET", "/__down?bytes=0")
        if answer.read(4096) and answer.read(1):
            raise Failed(t("speed_nothing"))
        took = (time.perf_counter() - start) * 1000
        own = sum(float(one) for one in re.findall(r"cfSpeed\w+;dur=([0-9]{1,6}(?:[.][0-9]{1,6})?)", ", ".join(answer.headers.get_all("Server-Timing") or [])))
        return max(took - own, 0.1), answer.headers.get("CF-RAY", "")

    def close(self):
        self.link.close()


class Work:
    """What one direction has done so far. Each has its own, so a late connection of the first cannot disturb the second."""

    def __init__(self, name):
        self.name, self.end = name, False
        self.lock, self.lines = threading.Lock(), set()
        self.bytes, self.good, self.failed, self.problem = 0, False, 0, None

    def count(self, size):
        with self.lock:
            self.bytes += size

    def open(self):
        line = Line(SERVER)
        with self.lock:
            self.lines.add(line)
        return line

    def close(self, line):
        with self.lock:
            self.lines.discard(line)
        line.close()

    def moved(self):
        """What has arrived on the other side, not what only lies in the memory of this one."""
        with self.lock:
            return max(self.bytes - (sum(line.waiting() for line in self.lines) if self.name == "up" else 0), 0)

    def stop(self):
        self.end = True
        with self.lock:
            lines = list(self.lines)
        for line in lines:
            line.cut()


class Test:
    def __init__(self, show=lambda: None):
        self.show, self.part, self.silent, self.refused = show, "", False, False
        self.speeds = {"down": [], "up": []}  # Bits per second, one value for each step
        self.pings = {"idle": [], "down": [], "up": []}
        self.result = {"time": int(time.time())}

    # ── The parts ────────────────────────────────────────────────────
    def latency(self):
        self.part = "ping"
        line = Line(SERVER)
        guard = threading.Timer(PATIENCE, line.cut)
        guard.daemon = True
        guard.start()
        try:
            line.ping()  # Includes the handshake
            for _ in range(16):
                self.show()
                value, ray = line.ping()
                self.pings["idle"].append(value)
                time.sleep(0.05)
        finally:
            guard.cancel()
            line.close()
        idle = self.pings["idle"]
        self.result["ping"] = round(statistics.median(idle), 1)
        self.result["jitter"] = round(statistics.mean(abs(a - b) for a, b in zip(idle, idle[1:])), 1)
        place = re.search(r"-([A-Z]{3})$", ray)
        self.result["place"] = place[1] if place else ""

    def receive(self, line, work):
        answer = line.ask("GET", f"/__down?bytes={REQUEST}")
        empty = True
        while not work.end:
            # What is there, without waiting for a full buffer.
            size = len(answer.read1(PIECE * 16))
            if not size:
                if empty:
                    raise Failed(t("speed_nothing"))
                return
            empty, work.good = False, True
            work.count(size)

    def send(self, line, work):
        size = REQUEST
        noise, sent = os.urandom(PIECE), 0

        def pieces():
            nonlocal sent
            left = size
            while left and not work.end:
                piece = noise[:min(left, PIECE)]
                yield piece
                left -= len(piece)
                sent += len(piece)
                work.count(len(piece))
            if left:
                raise BrokenPipeError  # The time is over, the rest is not sent.
        try:
            line.ask("POST", "/__up", pieces(), size).read(4096)
            work.good = True
        except (OSError, http.client.HTTPException, Failed) as error:
            if work.end:
                return
            # Sent is not received: what was refused does not count. Often the reason is already there.
            work.count(-sent)
            if isinstance(error, OSError):
                try:
                    code = line.link.getresponse().status
                except (OSError, http.client.HTTPException):
                    raise error from None
                raise Failed(t("speed_refused", code)) from None
            raise

    def work(self, action, work):
        failed = 0
        while not work.end and failed < 3:
            line = work.open()
            try:
                while not work.end:
                    action(line, work)
                    failed = 0
            except (OSError, http.client.HTTPException, Failed, ValueError) as error:
                if not work.end:
                    failed += 1
                    with work.lock:
                        work.failed += 1
                        # A refusal says more than a connection that broke because of it.
                        if isinstance(error, Failed) or not work.problem:
                            work.problem = str(error)
                    time.sleep(0.3)
            finally:
                work.close(line)

    def probe(self, work):
        """Answers of a separate connection while the others are busy."""
        line = None
        while not work.end:
            try:
                if line is None:
                    line = Line(SERVER)
                    with work.lock:
                        work.lines.add(line)
                    line.ping()
                value = line.ping()[0]
                if not work.end:
                    self.pings[work.name].append(value)
            except (OSError, http.client.HTTPException, Failed, ValueError) as error:
                # The service does not want to answer. The line is not to blame for that.
                self.refused = self.refused or isinstance(error, Failed)
                if line:
                    work.close(line)
                line = None
            time.sleep(0.15)
        if line:
            work.close(line)

    def transfer(self, name):
        self.part, self.refused, work = name, False, Work(name)
        action = self.receive if name == "down" else self.send
        threads = [threading.Thread(target=self.work, args=(action, work), daemon=True) for _ in range(STREAMS)]
        threads.append(threading.Thread(target=self.probe, args=(work,), daemon=True))
        start = last = time.monotonic()
        before = warm = count = 0
        begun, early = None, False
        for one in threads:
            one.start()
        try:
            while True:
                time.sleep(STEP)
                now, count = time.monotonic(), max(work.moved(), count)
                self.speeds[name].append((count - before) * 8 / (now - last))
                before, last = count, now
                if begun is None and now - start >= WARM:
                    begun, warm = now, count
                self.show()
                early = not any(one.is_alive() for one in threads[:-1])
                if early or now - start >= SECONDS or count >= MOST or now - start >= ENOUGH[0] and count >= ENOUGH[1]:
                    count = work.moved()
                    break
        finally:
            work.stop()
        # A very fast line can reach the limit before it is warm. Then everything counts.
        if begun is None or now - begun < 0.5:
            begun, warm = start, 0
        speed = max(count - warm, 0) * 8 / (now - begun)
        if early or not speed or work.failed >= STREAMS and not work.good:
            raise Failed(look.clean(work.problem) if work.problem else t("speed_nothing"))
        for one in threads:
            one.join(0.5)
        self.result[name] = round(speed)
        self.result[f"{name}_bytes"] = count
        loaded = self.pings[name]
        self.result[f"{name}_ping"] = round(statistics.median(loaded), 1) if loaded else None
        # So busy that no question came through at all.
        self.silent = self.silent or not loaded and not self.refused and now - start > 3

    def run(self):
        try:
            self.latency()
            self.transfer("down")
            self.transfer("up")
        except (OSError, http.client.HTTPException, ValueError) as error:
            raise Failed(t("speed_no_net", look.clean(error))) from None
        loaded = [self.result[name] for name in ("down_ping", "up_ping") if self.result[name] is not None]
        more = max(loaded) - self.result["ping"] if loaded else None
        self.result["grade"] = "F" if self.silent else grade(more)
        self.part = ""
        return self.result


def grade(more):
    if more is None:
        return ""
    return next((name for limit, name in GRADES if more < limit), "F")


def speed(bits):
    """Megabits with a sensible number of digits, and gigabits from a thousand on."""
    for unit, factor in (("Mbit/s", 1e6), ("Gbit/s", 1e9)):
        value = bits / factor
        if value < 999.5 or factor == 1e9:
            return num(value, 2 if value < 10 else 1 if value < 100 else 0), unit


def fits(result):
    """What the connection is good enough for."""
    down, up = result["down"] / 1e6, result["up"] / 1e6
    if result.get("grade") == "":
        # Nobody knows how it answers under load.
        return [("web", down >= 10), ("video", down >= 25)]
    # No answer at all is the worst one.
    loaded = max(result[name] if result[name] is not None else math.inf for name in ("down_ping", "up_ping"))
    return [("web", down >= 10), ("video", down >= 25), ("call", down >= 4 and up >= 4 and loaded < 200), ("game", down >= 10 and result["ping"] < 60 and loaded < 120)]


# ── Drawing ──────────────────────────────────────────────────────────
def half(test, name, w):
    """One direction: a large number and its curve."""
    values, result = test.speeds[name], test.result.get(name)
    live = test.part == name
    now = result if result is not None else statistics.mean(values[-8:]) if values else None
    head = ink("accent" if live or result else "muted", ("󰇚 " if name == "down" else "󰕒 ") + t(f"speed_{name}"), True)
    lines = [head, ""]
    if now is None:
        lines += [ink("bg_sel", "···"), "", ""]
    else:
        text, unit = speed(now)
        rows = big(text, ("blue", "cyan") if name == "down" else ("pink", "purple"))
        lines += [rows[0], rows[1], rows[2] + " " + ink("fg_dim", unit)]
    lines += ["", *graph(stretched(values, (w - 1) * 2, result is not None), w - 1, 4, None, ("blue", "cyan") if name == "down" else ("purple", "pink"))]
    return lines


def stretched(values, room, done=False):
    """The whole test over the whole width, with a place for what is still to come."""
    # Calmed a little: the packets arrive in waves. What the system only took into its memory at the start is no speed.
    top = max(values[5:], default=max(values, default=0))
    values = [min(statistics.mean(values[max(i - 2, 0):i + 3]), top) for i in range(len(values))]
    most = max(len(values), 0 if done else round(SECONDS / STEP))
    return [values[i * most // room] if i * most // room < len(values) else 0.0 for i in range(room)] if values else []


def card(test, w):
    room, w = w - 1, min(max(w - 1, 20), 90)
    side = (w - 6) // 2
    result, pings = test.result, test.pings
    place = result.get("place")
    lines = ["", between(ink("accent", "  NOCTRA", True) + ink("fg_dim", f"  󰛳 {t('speed_title')}"), ink("muted", f"Cloudflare {place}" if place else "Cloudflare"), w), ink("muted", "  " + "─" * (w - 2)), ""]
    if w >= 56:
        lines += ["  " + pad(a, side) + "  " + b for a, b in zip(half(test, "down", side), half(test, "up", side))]
    else:
        lines += ["  " + one for name in ("down", "up") for one in [*half(test, name, w - 3), ""]]
    idle = result.get("ping", statistics.median(pings["idle"]) if pings["idle"] else None)
    facts = []
    if idle is not None:
        facts.append(ink("fg", t("speed_ping") + " ") + ink("cyan", ms(idle), True))
    if "jitter" in result:
        facts.append(ink("fg", t("speed_jitter") + " ") + ink("cyan", ms(result["jitter"]), True))
    for name in ("down", "up"):
        busy = result.get(f"{name}_ping", statistics.median(pings[name]) if pings[name] else None)
        if busy is not None and idle is not None:
            facts.append(ink("fg", ("󰇚 " if name == "down" else "󰕒 ")) + ink(COLORS[grade(busy - idle)], "+" + ms(max(busy - idle, 0)), True))
        elif result.get(name) is not None:
            facts.append(ink("fg", ("󰇚 " if name == "down" else "󰕒 ")) + ink("red", "–", True))
    lines += ["", *flow(facts, w), ""]
    if "grade" in result:
        if result["grade"]:
            lines.append("  " + ink("bg", f" {result['grade']} ", True, COLORS[result["grade"]]) + "  " + ink("fg", look.cut(t("speed_grade_" + {"A+": "a", "D": "f"}.get(result["grade"], result["grade"].lower())), w - 10)))
        lines += flow([ink("green" if good else "red", "✓ " if good else "✗ ") + ink("fg" if good else "fg_dim", t("speed_for_" + name)) for name, good in fits(result)], w)
        lines.append("")
    else:
        lines += [ink("muted", "  " + look.cut(t("speed_running"), w - 3)), "", ""]
    return [look.fit(line, min(w, room)) for line in lines]


def ms(value):
    return f"{num(value, 1 if value < 10 else 0)} ms"


def flow(parts, w):
    """As many as fit next to each other."""
    lines = [""]
    for one in parts:
        if width(lines[-1]) + width(one) + 4 > w and lines[-1]:
            lines.append("")
        lines[-1] += ("   " if lines[-1] else "  ") + one
    return lines


def live():
    """Measures on the second screen. The result stays in the terminal like the output of any other command."""
    size, test = None, Test()

    def show():
        nonlocal size
        now = shutil.get_terminal_size()
        clear, size = "" if now == size else "\x1b[2J", now
        lines = card(test, now[0])[:now[1]]
        sys.stdout.write("\x1b[?2026h" + clear + "\x1b[H" + "\r\n".join(line + "\x1b[K" for line in lines) + "\x1b[J\x1b[?2026l")
        sys.stdout.flush()
    test.show = show
    stdin = sys.stdin.fileno() if sys.stdin.isatty() else None
    before = termios.tcgetattr(stdin) if stdin is not None else None
    try:
        if before:
            # Keys would write into the picture. Ctrl+C still works, Ctrl+Z would leave a shell on the wrong screen.
            quiet = termios.tcgetattr(stdin)
            quiet[3] &= ~(termios.ECHO | termios.ICANON)
            quiet[6][termios.VSUSP] = b"\0"
            termios.tcsetattr(stdin, termios.TCSADRAIN, quiet)
        sys.stdout.write("\x1b[?1049h\x1b[?25l\x1b[?7l")
        show()
        result = test.run()
    finally:
        sys.stdout.write("\x1b[?2026l\x1b[?25h\x1b[?7h\x1b[?1049l")
        sys.stdout.flush()
        if before:
            termios.tcsetattr(stdin, termios.TCSAFLUSH, before)
    print("\n".join(card(test, shutil.get_terminal_size().columns)))
    return result


# ── Results ──────────────────────────────────────────────────────────
def results():
    found = []
    for one in sensors.load(FILE, []):
        if (isinstance(one, dict) and all(isinstance(one.get(name), (int, float)) and 0 <= one[name] < 1e14 for name in ("time", "down", "up", "ping"))
                and one["time"] < 1e11 and isinstance(one.get("grade", ""), str)):
            found.append(one)
    return found


def keep(result):
    sensors.write(FILE, json.dumps([*results(), result][-KEEP:]) + "\n")


def history(form):
    found = results()
    if form == "json":
        print(json.dumps(found, indent=2))
        return 0
    if not found:
        print("  " + t("speed_none"))
        return 0
    w = shutil.get_terminal_size().columns
    print()
    for name, colors in (("down", ("blue", "cyan")), ("up", ("purple", "pink"))):
        values = [one[name] for one in found]
        middle, unit = speed(statistics.median(values))
        print("  " + ink("accent", pad(t(f"speed_{name}"), 10), True) + ink("fg", f"{t('speed_middle')} {middle} {unit}"))
        if len(values) > 1:
            print("\n".join("  " + line for line in graph(values, min(len(values) // 2 + 1, w - 4, 80), 3, None, colors)))
        print()
    for one in found[-15:]:
        when = time.strftime("%d.%m.%Y %H:%M" if look.LANG != "en" else "%Y-%m-%d %H:%M", time.localtime(one["time"]))
        note = one.get("grade") if one.get("grade") in COLORS else ""
        cells = [ink("fg_dim", when), *(ink("blue" if name == "down" else "purple", ("󰇚 " if name == "down" else "󰕒 ") + " ".join(speed(one[name])).rjust(12)) for name in ("down", "up")), ink("cyan", ms(one["ping"]).rjust(7))]
        print("  " + "  ".join(cells) + (ink(COLORS[note], "  " + note, True) if note else ""))
    print()
    return 0


def command(arguments):
    form = "json" if "--json" in arguments else ""
    rest = [one for one in arguments if one != "--json"]
    if rest == ["history"]:
        return history(form)
    if rest == ["history", "clear"]:
        FILE.unlink(missing_ok=True)
        print("  " + ink("green", "✓ ") + t("speed_cleared"))
        return 0
    if rest:
        print("  " + t("speed_usage"), file=sys.stderr)
        return 2
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
    try:
        if form or not sys.stdout.isatty():
            result = Test().run()
        else:
            result = live()
    except Failed as error:
        print("  " + ink("red", "✗ ") + str(error), file=sys.stderr)
        return 1
    if form:
        print(json.dumps(result, indent=2))
    elif not sys.stdout.isatty():
        for name in ("down", "up"):
            print(f"{t(f'speed_{name}')}: {' '.join(speed(result[name]))}")
        print(f"{t('speed_ping')}: {ms(result['ping'])}" + (f" ({result['grade']})" if result["grade"] else ""))
    else:
        used = look.size(result["down_bytes"] + result["up_bytes"])
        print(ink("muted", "  " + t("speed_used", used)))
    try:
        keep(result)
    except OSError as error:
        print("  " + ink("red", "✗ ") + look.clean(error), file=sys.stderr)
        return 1
    return 0
