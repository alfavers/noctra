#!/usr/bin/env python3
"""Noctra themes of the user: an assistant that makes them, checks the contrast and repairs it.

  noctra_theme.py new [name] [--from THEME] [--background #rrggbb] [--accent #rrggbb] [--light] [--soft|--strong] [--contrast]
                  edit <name> | check [name] [--fix] | import <file> [name]

A theme of the user is a file with colours, ~/.config/noctra/themes/<name>.theme. Nothing in it is ever run.
"""
import json
import math
import os
import random
import re
import sys
import tempfile
from pathlib import Path

HOME = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(HOME / "agent"), str(HOME / "gadgets")]
from noctra_agent import AgentError, single_line, t  # noqa: E402

BUILTIN = HOME / "themes"
OWN = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "noctra" / "themes"
GROUNDS = ("BG", "BG_ALT", "BG_SEL", "DIFF_ADD", "DIFF_ADD_EMPH", "DIFF_DEL", "DIFF_DEL_EMPH")
INKS = ("FG", "FG_DIM", "MUTED", "RED", "ORANGE", "YELLOW", "GREEN", "CYAN", "BLUE", "PURPLE", "PINK", "ACCENT")
KEYS = ("BG", "BG_ALT", "BG_SEL", *INKS, "DIFF_ADD", "DIFF_ADD_EMPH", "DIFF_DEL", "DIFF_DEL_EMPH")
HUES = {"RED": 17, "ORANGE": 55, "YELLOW": 92, "GREEN": 145, "CYAN": 200, "BLUE": 258, "PURPLE": 295, "PINK": 345}
VIVID = {"soft": 0.085, "normal": 0.125, "strong": 0.18}
RESERVED = ("auto", "new", "edit", "check", "import", "remove", "list", "show", "help")
HEX = re.compile(r"#?([0-9a-fA-F]{6}|[0-9a-fA-F]{3})")


# ── Colours ──────────────────────────────────────────────────────────
def to_hex(text):
    found = HEX.fullmatch(text.strip())
    if not found:
        return None
    digits = found[1] if len(found[1]) == 6 else "".join(one * 2 for one in found[1])
    return "#" + digits.lower()


def _linear(color):
    values = (int(color[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in values]


def contrast(one, two):
    """WCAG 2: from 1 to 21."""
    a, b = sorted(sum(share * v for share, v in zip((0.2126, 0.7152, 0.0722), _linear(color))) for color in (one, two))
    return (b + 0.05) / (a + 0.05)


def lch(color):
    """Lightness, strength and hue as the eye sees them (OKLCH)."""
    r, g, b = _linear(color)
    l, m, s = (v ** (1 / 3) for v in (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b, 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b,
                                      0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b))
    light = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    x, y = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s, 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    return light, math.hypot(x, y), math.degrees(math.atan2(y, x)) % 360


def color(light, strength, hue):
    """The nearest colour a screen can show: it loses strength, not lightness or hue."""
    light = min(max(light, 0), 1)

    def values(strength):
        x, y = strength * math.cos(math.radians(hue)), strength * math.sin(math.radians(hue))
        l, m, s = (v ** 3 for v in (light + 0.3963377774 * x + 0.2158037573 * y, light - 0.1055613458 * x - 0.0638541728 * y, light - 0.0894841775 * x - 1.2914855480 * y))
        return (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
                -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)
    low, high = 0, strength
    if not all(-0.0005 <= v <= 1.0005 for v in values(high)):
        for _ in range(16):
            middle = (low + high) / 2
            low, high = (middle, high) if all(-0.0005 <= v <= 1.0005 for v in values(middle)) else (low, middle)
        high = low
    out = []
    for v in values(high):
        v = min(max(v, 0), 1)
        out.append(round(255 * (12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055)))
    return "#%02x%02x%02x" % tuple(out)


def reach(ink, needs):
    """The same colour, only as much lighter or darker as the grounds [(ground, ratio)] ask for."""
    if all(contrast(ink, ground) >= ratio for ground, ratio in needs):
        return ink
    light, strength, hue = lch(ink)
    best = (0, ink)
    for end in (1, 0):
        found = [color(light + (end - light) * step / 100, strength, hue) for step in range(1, 101)]
        for step, one in enumerate(found):
            if all(contrast(one, ground) >= ratio for ground, ratio in needs):
                if not best[0] or step < best[0]:
                    best = (step + 1, one)
                break
    if best[0]:
        return best[1]
    # Nothing fits everywhere. Then black or white, whichever does better.
    return max(("#ffffff", "#000000"), key=lambda one: min(contrast(one, ground) / ratio for ground, ratio in needs))


# ── Rules ────────────────────────────────────────────────────────────
def needs(name, high):
    """Where a colour is used as text, and the contrast it needs there."""
    if high:
        close = 7 if name == "FG" else 4.5
        return [("BG", 7), ("BG_ALT", 7), ("DIFF_ADD", 7), ("DIFF_DEL", 7), ("BG_SEL", close), ("DIFF_ADD_EMPH", close), ("DIFF_DEL_EMPH", close)]
    if name == "FG":
        return [("BG", 7), ("BG_ALT", 4.5), ("BG_SEL", 4.5), ("DIFF_ADD", 4.5), ("DIFF_DEL", 4.5)]
    return [("BG", 4.5), ("BG_ALT", 4.5)] if name == "FG_DIM" else [("BG", 4.5)]


def worst(palette, name, high):
    """(ratio, needed, ground) of the place where this colour is hardest to read."""
    return min(((contrast(palette[name], palette[ground]), ratio, ground) for ground, ratio in needs(name, high)), key=lambda one: one[0] / one[1])


def failures(palette, high=False):
    return [name for name in INKS if worst(palette, name, high)[0] < worst(palette, name, high)[1]]


def derive(kind, ground, accent, vivid="normal", high=False, own=()):
    """A whole theme from a background and an accent. What the user chose stays, all the rest is made to fit."""
    own, dark = dict(own), kind == "dark"
    light, strength, hue = lch(ground)
    up, tint = 1 if dark else -1, min(strength, 0.045)
    out = {"BG": ground, "ACCENT": accent}
    out["BG_ALT"] = color(light + up * 0.035, tint, hue)
    out["BG_SEL"] = color(light + up * (0.13 if dark else 0.09), min(tint * 1.6 + 0.01, 0.06), hue)
    for name, turn in (("ADD", 150), ("DEL", 12)):
        out[f"DIFF_{name}"] = color(light + up * (0.10 if dark else 0.035), 0.045 if dark else 0.04, turn)
        out[f"DIFF_{name}_EMPH"] = color(light + up * (0.23 if dark else 0.12), 0.08, turn)
    if high:
        # Darker grounds leave room for coloured letters.
        for name, step in (("BG_SEL", 0.18 if dark else 0.07), ("DIFF_ADD_EMPH", 0.19 if dark else 0.08), ("DIFF_DEL_EMPH", 0.19 if dark else 0.08)):
            _, much, turn = lch(out[name])
            out[name] = color(light + up * step, much, turn)
    out.update({name: value for name, value in own.items() if name in GROUNDS})
    for name, far in (("FG", 0.90 if dark else 0.28), ("FG_DIM", 0.76 if dark else 0.43), ("MUTED", 0.63 if dark else 0.55)):
        out[name] = color(far, min(tint, 0.03), hue)
    for name, turn in HUES.items():
        out[name] = color((0.87 if name == "YELLOW" else 0.79) if dark else 0.50, VIVID[vivid], turn)
    for name in INKS:
        if name in own:
            out[name] = own[name]
        elif name != "ACCENT":
            out[name] = reach(out[name], [(out[ground], ratio) for ground, ratio in needs(name, high)])
    return {name: out[name] for name in KEYS}


def kind_of(ground):
    return "dark" if contrast(ground, "#ffffff") >= contrast(ground, "#000000") else "light"


def repaired(palette, high=False):
    """Every colour that is hard to read moves as little as possible. The backgrounds only move if nothing else helps."""
    out = dict(palette)
    ends = ("#ffffff", "#000000")
    end = max(ends, key=lambda one: contrast(one, out["BG"]))
    for name in GROUNDS:
        # On a medium grey no text is readable, and all grounds need the same side.
        limit = 12 if high and name in ("BG", "BG_ALT", "DIFF_ADD", "DIFF_DEL") else 8 if high or name in ("BG", "BG_ALT") else 5.5
        out[name] = reach(out[name], [(end, limit)])
    for name in INKS:
        out[name] = reach(out[name], [(out[ground], ratio) for ground, ratio in needs(name, high)])
    return out


# ── Files ────────────────────────────────────────────────────────────
def available():
    return sorted({one.stem for one in BUILTIN.glob("*.sh")} | {one.stem for one in OWN.glob("*.theme") if good_name(one.stem) and one.is_file()})


def good_name(name, new=True):
    return bool(re.fullmatch(r"[a-z][a-z0-9-]{0,23}", name)) and name not in RESERVED and not (new and (BUILTIN / f"{name}.sh").is_file())


def wanted_name(name):
    if not good_name(name):
        raise AgentError(t("theme_bad_name", single_line(name, 40)))
    return name


def own_colours(text):
    """The same reading as theme_load in lib/theme.sh: one colour in a line, what is missing comes from a theme of Noctra."""
    colors = {name: value.lower() for name, value in re.findall(r"^([A-Z_]+)=(#[0-9a-fA-F]{6})(?![#0-9a-fA-F])", text, re.M) if name in KEYS}
    if not colors:
        return None
    kind = "light" if re.search(r"^THEME_KIND=light", text, re.M) else "dark"
    base = parse((BUILTIN / ("night.sh" if kind == "dark" else "dawn.sh")).read_text("utf-8"))[1]
    return kind, {**base, **colors}


def parse(text):
    """The colours of a file of Noctra. Everything else in it is ignored."""
    found = dict(re.findall(r"(?:^|\s)([A-Z_]+)=(#[0-9a-fA-F]{6}|\$[A-Z_]+|dark|light)(?=\s|$)", text))
    colors = {name: value.lower() for name, value in found.items() if name in KEYS and value.startswith("#")}
    if found.get("ACCENT", "$").startswith("$") and found.get("ACCENT", "$")[1:] in colors:
        colors["ACCENT"] = colors[found["ACCENT"][1:]]
    if "BG" not in colors:
        return None
    kind = found.get("THEME_KIND", "dark")
    if len(colors) < len(KEYS):
        base = parse((BUILTIN / ("night.sh" if kind == "dark" else "dawn.sh")).read_text("utf-8"))
        colors = {**base[1], **colors}
    return kind, {name: colors[name] for name in KEYS}


def read(name):
    own = OWN / f"{name}.theme"
    file = own if good_name(name) and own.is_file() else BUILTIN / f"{name}.sh"
    if name not in available():
        raise AgentError(t("theme_unknown", single_line(name, 40), " ".join(available())))
    try:
        text = file.read_text("utf-8", "replace")[:20_000]
        found = own_colours(text) if file == own else parse(text)
    except OSError as error:
        raise AgentError(t("theme_broken", single_line(error))) from None
    if not found:
        raise AgentError(t("theme_broken", str(file)))
    return found


def write(name, kind, palette):
    try:
        _write(name, kind, palette)
    except (OSError, RuntimeError) as error:  # For example a link in a circle or a folder that belongs to somebody else.
        raise AgentError(t("theme_broken", single_line(error))) from None


def _write(name, kind, palette):
    OWN.mkdir(parents=True, exist_ok=True)
    file = (OWN / f"{name}.theme").resolve()  # Some keep the real file in a folder of their own.
    text = "# A theme of Noctra: only colours, nothing in here is run. Change it with: noctra theme edit " + name + "\n"
    text += f"THEME_KIND={kind}\n" + "".join(f"{key}={palette[key]}\n" for key in KEYS)
    handle, temporary = tempfile.mkstemp(dir=file.parent, prefix=".new-")
    try:
        with os.fdopen(handle, "w", encoding="utf-8") as new:
            new.write(text)
        os.chmod(temporary, 0o644)
        os.replace(temporary, file)
    except BaseException:
        Path(temporary).unlink(missing_ok=True)
        raise


def foreign(text):
    """The colours of another terminal: kitty, Ghostty, Windows Terminal (JSON) or a theme of Noctra."""
    lines = [line for line in text.splitlines() if len(line) < 200]
    found = parse("\n".join(lines))
    if found:
        return found
    values = {}
    try:
        data = json.loads(text)
        names = ("black", "red", "green", "yellow", "blue", "purple", "cyan", "white", "brightBlack", "brightRed", "brightGreen", "brightYellow", "brightBlue", "brightPurple", "brightCyan", "brightWhite")
        if isinstance(data, dict):
            values = {str(names.index(key)) if key in names else {"cursorColor": "cursor", "selectionBackground": "selection"}.get(key, key): to_hex(value)
                      for key, value in data.items() if isinstance(value, str)}
    except (ValueError, RecursionError):
        for line in lines:
            one = re.match(r"\s*(?:palette\s*=\s*(\d+)\s*=|color(\d+)\s+|(background|foreground|cursor|cursor-color|selection_background|selection-background)[\s=]+)\s*(#?[0-9a-fA-F]{6})\s*(?:#.*)?$", line)
            if one:
                name = one[1] or one[2] or one[3]
                values[{"cursor-color": "cursor"}.get(name, "selection" if name.startswith("selection") else name)] = to_hex(one[4])
    ground = values.get("background")
    if not ground:
        raise AgentError(t("theme_no_colours"))
    kind = kind_of(ground)
    places = {"FG": "foreground", "MUTED": "8", "RED": "1", "GREEN": "2", "YELLOW": "3", "BLUE": "4", "PURPLE": "5", "CYAN": "6", "ORANGE": "16", "PINK": "13", "BG_SEL": "selection"}
    own = {name: values[place] for name, place in places.items() if values.get(place)}
    if "BG_SEL" in own and contrast(own["BG_SEL"], own.get("FG", "#888888")) < 4.5:
        del own["BG_SEL"]  # Many terminals change the colour of the letters in a selection as well.
    if own.get("PINK") == own.get("PURPLE"):
        own.pop("PINK", None)
    accent = own.get("PURPLE") or own.get("BLUE") or color(0.75 if kind == "dark" else 0.5, 0.13, 295)
    return kind, derive(kind, ground, accent, own=own)


# ── Commands ─────────────────────────────────────────────────────────
def names():
    return dict(zip(KEYS, t("theme_colours").split("|")))


def report(palette, high=False):
    """One line for each colour: contrast at the hardest place."""
    from noctra_gadgets import ink, num, pad
    plain = not sys.stdout.isatty() or os.environ.get("NO_COLOR")
    label = names()
    lines = []
    for name in INKS:
        ratio, need, ground = worst(palette, name, high)
        good = ratio >= need
        text = pad(label[name], 18), palette[name], f"{num(math.floor(ratio * 10) / 10):>5}:1", "✓" if good else "✗", "" if good else t("theme_needs", num(need), label[ground])
        lines.append("  ".join(text).rstrip() if plain else f"  {ink(palette[name], '██')} {ink('fg', text[0])}{ink('muted', text[1])} {ink('fg_dim', text[2])}  "
                     + ink("green" if good else "red", f"{text[3]} {text[4]}"))
    return "\n".join(lines)


def result(name):
    """The shell applies the theme afterwards."""
    if os.environ.get("NOCTRA_THEME_RESULT"):
        Path(os.environ["NOCTRA_THEME_RESULT"]).write_text(name + "\n", "utf-8")


def options(arguments, flags, values):
    found, rest, items = {}, [], iter(arguments)
    for one in items:
        if one in flags:
            found[one] = True
        elif one in values:
            found[one] = next(items, "")
        elif one.startswith("-"):
            raise AgentError(t("theme_usage"))
        else:
            rest.append(one)
    return found, rest


def main(arguments):
    command, *rest = arguments or ["new"]
    if command in ("new", "edit"):
        given, rest = options(rest, ("--light", "--dark", "--soft", "--strong", "--contrast"), ("--from", "--background", "--accent"))
        if len(rest) > 1 or (command == "edit" and (len(rest) != 1 or given)):
            raise AgentError(t("theme_usage"))
        colors = {}
        for one in ("--background", "--accent"):
            if one in given:
                colors[one] = to_hex(given[one])
                if not colors[one]:
                    raise AgentError(t("theme_bad_colour", single_line(given[one], 30)))
        name = rest[0] if rest else ""
        if command == "new" and name and (OWN / f"{wanted_name(name)}.theme").exists():
            raise AgentError(t("theme_exists", name, name))
        import noctra_themeview as view
        state = view.State()
        if command == "edit" or "--from" in given:
            state.take(*read(name if command == "edit" else given["--from"]))
        if command == "edit" and not (OWN / f"{name}.theme").is_file():
            name = ""  # A theme that comes with Noctra stays as it is. The result gets a name of its own.
        state.name = name
        state.vivid = "soft" if "--soft" in given else "strong" if "--strong" in given else state.vivid
        state.high = "--contrast" in given
        side = "light" if "--light" in given else "dark" if "--dark" in given else None
        if side and colors.get("--background") and kind_of(colors["--background"]) != side:
            raise AgentError(t("theme_side", colors["--background"]))
        state.start(colors.get("--background"), colors.get("--accent"), side)
        if colors and name:
            # Everything is said already: no questions.
            palette = repaired(state.palette(), state.high)
            write(name, state.kind, palette)
            print(report(palette, state.high))
            for one, key in (("--background", "BG"), ("--accent", "ACCENT")):
                if one in colors and colors[one] != palette[key]:
                    print("  " + t("theme_adjusted", names()[key], colors[one], palette[key]))
        elif not (sys.stdin.isatty() and sys.stdout.isatty()):
            raise AgentError(t("theme_usage"))
        else:
            name = view.View(state, command == "edit" and bool(name)).run()
            if not name:
                return 4
        result(name)
        return 0
    if command == "check":
        given, rest = options(rest, ("--fix", "--contrast"), ())
        if len(rest) != 1:
            raise AgentError(t("theme_usage"))
        kind, palette = read(rest[0])
        high = "--contrast" in given
        if "--fix" in given:
            if not (OWN / f"{rest[0]}.theme").is_file():
                raise AgentError(t("theme_builtin", rest[0]))
            if failures(palette, high):
                palette = repaired(palette, high)
                write(rest[0], kind, palette)
                result(rest[0])
        print(report(palette, high))
        return 3 if failures(palette, high) else 0
    if command == "import" and 1 <= len(rest) <= 2:
        file = Path(rest[0])
        try:
            if not file.is_file():
                raise AgentError(t("theme_no_file", single_line(rest[0], 100)))
            with open(file, "rb") as handle:
                text = handle.read(300_000).decode("utf-8", "replace")
        except OSError as error:
            raise AgentError(t("theme_broken", single_line(error))) from None
        name = rest[1] if len(rest) == 2 else re.sub(r"[^a-z0-9]+", "-", file.stem.lower()).strip("-")[:24].strip("-")
        if (OWN / f"{wanted_name(name)}.theme").exists():
            raise AgentError(t("theme_exists", name, name))
        kind, palette = foreign(text)
        write(name, kind, palette)
        print(report(palette))
        result(name)
        return 3 if failures(palette) else 0
    raise AgentError(t("theme_usage"))


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except AgentError as problem:
        print(f"  \x1b[31m✗\x1b[0m {problem}" if sys.stderr.isatty() else f"  ✗ {problem}", file=sys.stderr)
        sys.exit(2)
    except KeyboardInterrupt:
        sys.exit(130)
