"""The assistant of `noctra theme new`: choices on the left, a live picture on the right, the contrast next to every colour."""
import os
import random
import select
import signal
import sys
import termios
import tty

import noctra_gadgets as look
import noctra_theme as theme
import scene
from noctra_agent import AgentError, single_line, t
from noctra_gadgets import between, cut, ink, num, pad, width

UP, DOWN, RIGHT, LEFT = (("\x1b[A", "\x1bOA", "k"), ("\x1b[B", "\x1bOB", "j"), ("\x1b[C", "\x1bOC", "l"), ("\x1b[D", "\x1bOD", "h"))
ENTER, BACK = ("\r", "\n"), ("\x7f", "\x08")
CHOICES = ("kind", "BG", "ACCENT", "vivid", "high")
ROWS = (*CHOICES, *(name for name in theme.INKS if name != "ACCENT"), *(name for name in theme.GROUNDS if name != "BG"))
LEFT_SIDE = 43


class State:
    """What the user decided. Everything else follows from it."""

    def __init__(self):
        self.kind, self.ground, self.accent, self.vivid, self.high, self.own, self.name = "dark", None, None, "normal", False, {}, ""
        self.ready = (None, None)

    def take(self, kind, palette):
        self.kind, self.ground, self.accent = kind, palette["BG"], palette["ACCENT"]
        self.own = {name: value for name, value in palette.items() if name not in ("BG", "ACCENT")}

    def start(self, ground, accent, kind):
        if ground:
            kind = kind or theme.kind_of(ground)
        changed, taken = kind and kind != self.kind, bool(self.own)
        if changed or ground:
            self.own = {}
        self.kind = kind or self.kind
        self.ground = ground or (None if changed else self.ground) or ("#10141f" if self.kind == "dark" else "#f8f9fc")
        self.accent = accent or self.accent or "#5fd0b8"
        if not accent and not (taken and self.own):
            self.fit_accent()

    def fit_accent(self):
        self.accent = theme.reach(self.accent, [(self.ground, 7 if self.high else 4.5)])

    def copy(self):
        other = State()
        other.__dict__.update({**self.__dict__, "own": dict(self.own)})
        return other

    def values(self):
        return self.kind, self.ground, self.accent, self.vivid, self.high, tuple(sorted(self.own.items()))

    def palette(self):
        if self.ready[0] != self.values():
            self.ready = (self.values(), theme.derive(self.kind, self.ground, self.accent, self.vivid, self.high, self.own))
        return self.ready[1]

    def put(self, name, value):
        if name == "BG":
            self.ground = value
            if theme.kind_of(value) != self.kind:
                # The old colours were made for the other side.
                self.kind, self.own = theme.kind_of(value), {}
                self.fit_accent()
        elif name == "ACCENT":
            self.accent = value
        else:
            self.own[name] = value

    def turn_kind(self):
        _, strength, hue = theme.lch(self.ground)
        self.kind = "light" if self.kind == "dark" else "dark"
        self.ground = theme.color(0.2 if self.kind == "dark" else 0.98, min(strength, 0.03 if self.kind == "dark" else 0.012), hue)
        self.own = {}
        self.fit_accent()

    def dice(self):
        hue = random.uniform(0, 360)
        self.ground = theme.color(random.uniform(0.15, 0.24), random.uniform(0.008, 0.035), hue) if self.kind == "dark" else theme.color(random.uniform(0.965, 0.99), random.uniform(0.003, 0.012), hue)
        self.accent = theme.color(0.78 if self.kind == "dark" else 0.5, random.uniform(0.1, 0.17), hue + random.choice((0, 40, 120, 180, 220, 300)))
        self.own = {}
        self.fit_accent()

    def repair(self):
        palette = theme.repaired(self.palette(), self.high)
        self.take(self.kind, palette)


def seg(text, front, ground, bold=False):
    a, b = scene.rgb(front), scene.rgb(ground)
    return "\x1b[%s38;2;%d;%d;%d;48;2;%d;%d;%dm%s\x1b[0m" % ("1;" if bold else "", *a, *b, text)


def picture(p, w):
    """How the theme looks at work."""
    def row(*parts, ground="BG"):
        out, left = "", w
        for text, front, *more in parts:
            text = cut(text, left) if width(text) > left else text
            out += seg(text, p[front], p[more[0] if more and more[0] else ground], len(more) > 1)
            left -= width(text)
        return out + seg(" " * left, p["FG"], p[ground])
    code = [
        row((" main ", "BG", "ACCENT", True), (" 1 zsh ", "FG_DIM"), (" 2 nvim ", "FG", "BG_SEL", True), (" 3 logs ", "FG_DIM"), ground="BG_ALT"),
        row(),
        row((" ~/shop ", "BLUE"), (" main ", "PURPLE"), ("✗2 ", "RED"), ("❯ ", "ACCENT"), ("git diff", "FG")),
        row(),
        row((" // deploy.ts", "MUTED")),
        row((" export async ", "PINK"), ("function ", "PURPLE"), ("deploy", "BLUE"), ("() {", "FG_DIM")),
        row(("   const ", "PURPLE"), ("app ", "FG"), ("= ", "CYAN"), ("await ", "PINK"), ("build", "BLUE"), ('("main")', "GREEN")),
        row(("   return ", "PURPLE"), ("app", "FG"), (".", "FG_DIM"), ("publish", "BLUE"), ("({ retries: ", "FG"), ("3", "ORANGE"), (" })", "FG")),
        row((" }", "FG_DIM")),
        row(),
        row((" - retries: ", "FG"), ("1", "FG", "DIFF_DEL_EMPH"), ground="DIFF_DEL"),
        row((" + retries: ", "FG"), ("3", "FG", "DIFF_ADD_EMPH"), ground="DIFF_ADD"),
        row(),
        row((" ▌ README.md    4 KB", "FG"), ground="BG_SEL"),
        row(("   package.json 2 KB", "FG_DIM")),
        row(),
        row((" ✓ ", "GREEN"), ("12 tests ", "FG"), (" ⚠ ", "YELLOW"), ("1 ", "FG"), (" ✗ ", "RED"), ("0", "FG")),
        row(),
        row(*((" ███", name) for name in ("RED", "ORANGE", "YELLOW", "GREEN"))),
        row(*((" ███", name) for name in ("CYAN", "BLUE", "PURPLE", "PINK"))),
        row(),
    ]
    return code


class View:
    def __init__(self, state, same=False):
        self.state, self.same = state, same
        self.spot = self.top = 0
        self.past, self.note, self.prompt, self.sure = [], ("", ""), None, ""
        self.done = ""
        self.shown, self.wide = [], 0
        self.first = state.values()
        self.label = theme.names()

    # ── Drawing ──────────────────────────────────────────────────────
    def rows(self, h):
        palette, out = self.state.palette(), []
        self.top = min(max(self.top, self.spot - h + 1), self.spot)
        for i, name in enumerate(ROWS[self.top:self.top + h], self.top):
            on = i == self.spot
            text = {"kind": t("theme_kind"), "vivid": t("theme_vivid"), "high": t("theme_goal")}.get(name) or self.label[name]
            line = (ink("accent", " ▌ ") if on else "   ") + ink("fg" if on else "fg_dim", pad(cut(text, 16), 17), on)
            if name in palette:
                chosen = name in ("BG", "ACCENT") or name in self.state.own
                line += ink(palette[name], "██") + ink("fg" if chosen else "muted", f" {palette[name]}")
                if name in theme.INKS:
                    ratio, need, _ = theme.worst(palette, name, self.state.high)
                    line += ink("fg_dim", f"{num(int(ratio * 10) / 10):>6} ") + (ink("green", "✓") if ratio >= need else ink("red", "✗", True))
            else:
                value = {"kind": t("theme_" + self.state.kind), "vivid": t("theme_" + self.state.vivid), "high": t("theme_high" if self.state.high else "theme_normal")}[name]
                line += ink("accent" if on else "fg", f"‹ {cut(value, 18)} ›")
            out.append(line)
        return out

    def view(self, w, h):
        title = self.state.name or t("theme_nameless")
        bad = len(theme.failures(self.state.palette(), self.state.high))
        state = ink("red", "✗ " + t("theme_bad", bad)) if bad else ink("green", "✓ " + t("theme_good"))
        lines = [between(ink("accent", "  NOCTRA", True) + ink("fg_dim", f"  󰏘  {title}"), state + " ", w - 1), ""]
        room = h - 4
        left = self.rows(room)
        wide = min(w - LEFT_SIDE - 3, 60)
        right = picture(self.state.palette(), wide)[:room] if wide >= 28 else []
        for i in range(room):
            one = left[i] if i < len(left) else ""
            lines.append(pad(one, LEFT_SIDE) + "  " + right[i] if i < len(right) else look.fit(one, w - 1))
        note = self.note[1]
        if self.prompt or width(note) <= w - 4:
            return [*lines, "  " + ink(self.note[0], cut(note, w - 4)) if self.prompt and note else "", self.foot(w - 1)]
        # A long message takes the empty line as well.
        begin = max(note.rfind(" ", 0, w - 4), 1)
        return [*lines, "  " + ink(self.note[0], cut(note[:begin], w - 4)), "  " + ink(self.note[0], cut(note[begin:].strip(), w - 4))]

    def foot(self, w):
        if self.prompt:
            kind, text = self.prompt
            return "  " + ink("accent", t("theme_ask_name" if kind == "name" else "theme_ask_colour") + " ❯ ", True) + ink("fg", text[-max(w - 34, 7):]) + ink("bg", " ", ground="accent")
        if self.note[1]:
            return "  " + ink(self.note[0], cut(self.note[1], w - 3))
        parts = t("theme_keys").split(" · ")
        # The middle gives way. The first and the last two stay, and the repair as long as there is something to repair.
        keep = {parts[0], *parts[-2:], *(one for one in parts if one.startswith("f ") and theme.failures(self.state.palette(), self.state.high))}
        for one in reversed(parts[:]):
            if one not in keep and width(" · ".join(parts)) > w - 3:
                parts.remove(one)
        return "  " + ink("muted", cut(" · ".join(parts), w - 3))

    # ── Keys ─────────────────────────────────────────────────────────
    def remember(self):
        self.past = [*self.past, self.state.copy()][-200:]

    def shift(self, name, light=0, strength=0, hue=0):
        """One step for a colour. Letters stay readable while their hue changes."""
        palette = self.state.palette()
        a, b, c = theme.lch(palette[name])
        if hue and b < 0.012:
            b = 0.012 if name in theme.GROUNDS else 0.04
        value = theme.color(a + light, max(b + strength, 0), c + hue)
        if hue and name in theme.INKS:
            value = theme.reach(value, [(palette[ground], ratio) for ground, ratio in theme.needs(name, self.state.high)])
        self.state.put(name, value)

    def typed(self, key):
        kind, text = self.prompt
        self.note = ("", "")
        if key in ("\x1b", "\x03"):
            self.prompt = None
        elif key in BACK:
            self.prompt = (kind, text[:-1])
        elif key == "\x15":
            self.prompt = (kind, "")
        elif key in ENTER:
            self.prompt = None
            if kind == "colour":
                value = theme.to_hex(text)
                if value:
                    self.remember()
                    self.state.put(ROWS[self.spot], value)
                elif text:
                    self.note = ("red", t("theme_bad_colour", single_line(text, 20)))
            elif text:
                self.state.name = text
                self.save()
                if not self.done:
                    self.state.name, self.prompt = "", (kind, text)
        elif len(key) == 1 and key.isprintable() and len(text) < 24:
            key = key.lower() if kind == "name" else key
            self.prompt = (kind, text + ("-" if key == " " and kind == "name" else key))

    def save(self):
        name = self.state.name
        if not name:
            self.prompt = ("name", "")
            return
        try:
            theme.wanted_name(name)
            if (theme.OWN / f"{name}.theme").exists() and not self.same:
                raise AgentError(t("theme_exists", name, name))
            theme.write(name, self.state.kind, self.state.palette())
            self.done = name
        except (AgentError, OSError) as error:
            self.note = ("red", single_line(error))

    def key(self, key):
        """False ends the assistant."""
        if self.prompt:
            self.typed(key)
            return not self.done
        sure, self.sure, self.note = self.sure, "", ("", "")
        name, palette = ROWS[self.spot], self.state.palette()
        if key in ("q", "\x03", "\x1b"):
            if self.state.values() == self.first or sure == "quit":
                return False
            self.sure, self.note = "quit", ("yellow", t("theme_unsaved"))
        elif key in UP or key in DOWN:
            self.spot = min(max(self.spot + (1 if key in DOWN else -1), 0), len(ROWS) - 1)
        elif key == "s":
            bad = len(theme.failures(palette, self.state.high))
            if bad and sure != "save":
                self.sure, self.note = "save", ("yellow", t("theme_anyway", bad))
            else:
                self.save()
                return not self.done
        elif key == "u":
            if self.past:
                self.state = self.past.pop()
        elif key == "z":
            self.remember()
            self.state.dice()
        elif key == "f":
            if theme.failures(palette, self.state.high):
                self.remember()
                self.state.repair()
        elif key in LEFT or key in RIGHT or (key in (*ENTER, " ") and name in ("kind", "vivid", "high")):
            self.remember()
            step = -1 if key in LEFT else 1
            if name == "kind":
                self.state.turn_kind()
            elif name == "vivid":
                kinds = list(theme.VIVID)
                self.state.vivid = kinds[(kinds.index(self.state.vivid) + step) % len(kinds)]
                self.state.own = {one: value for one, value in self.state.own.items() if one not in theme.HUES}
            elif name == "high":
                self.state.high = not self.state.high
            else:
                self.shift(name, hue=5 * step)
        elif name in palette and key in ("+", "-", "=", "<", ">", ",", "."):
            self.remember()
            self.shift(name, light=0.01 * ((key in "+=") - (key == "-")), strength=0.008 * ((key in ">.") - (key in "<,")))
        elif name in palette and key in ENTER:
            self.prompt = ("colour", "")
        elif name in palette and key in BACK:
            self.remember()
            self.state.own.pop(name, None)
        return True

    # ── Screen ───────────────────────────────────────────────────────
    def paint(self):
        w, h = os.get_terminal_size(sys.stdout.fileno())
        lines = self.view(max(w, 30), max(h, 7))[:h]
        if len(self.shown) != h or self.wide != w:
            self.shown, self.wide = [None] * h, w
            sys.stdout.write("\x1b[2J")
        out = [f"\x1b[{i + 1};1H{line}\x1b[0m\x1b[K" for i, line in enumerate(lines) if line != self.shown[i]]
        if out:
            sys.stdout.write("\x1b[?2026h" + "".join(out) + "\x1b[?2026l")
            sys.stdout.flush()
        self.shown = [*lines, *[None] * (h - len(lines))]

    def run(self):
        """The name of the saved theme, or nothing."""
        stdin = sys.stdin.fileno()
        before = termios.tcgetattr(stdin)
        for name in (signal.SIGTERM, signal.SIGHUP):
            signal.signal(name, lambda *_: sys.exit(0))
        rest = ""
        try:
            tty.setcbreak(stdin)
            quiet = termios.tcgetattr(stdin)
            quiet[3] &= ~termios.ISIG
            termios.tcsetattr(stdin, termios.TCSADRAIN, quiet)
            sys.stdout.write("\x1b[?1049h\x1b[?25l\x1b[?7l")
            while True:
                self.paint()
                if not select.select([stdin], [], [], 0.4)[0]:
                    continue
                data = os.read(stdin, 1024)
                if not data:
                    return ""
                keys, rest = look.split_keys(rest + data.decode("utf-8", "ignore"))
                if rest == "\x1b":
                    keys, rest = [*keys, rest], ""
                for key in keys:
                    if not self.key(key):
                        return self.done
        except KeyboardInterrupt:
            return ""
        finally:
            sys.stdout.write("\x1b[?2026l\x1b[0m\x1b[?7h\x1b[?25h\x1b[?1049l")
            sys.stdout.flush()
            termios.tcsetattr(stdin, termios.TCSADRAIN, before)
