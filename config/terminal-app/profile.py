"""Writes a profile for Terminal.app: profile.py name background foreground cursor selection 16-colours..."""
import plistlib
import sys

UID = plistlib.UID
NAMES = ["Black", "Red", "Green", "Yellow", "Blue", "Magenta", "Cyan", "White"]


def archive(value, *more, kind):
    """The format in which macOS stores objects such as colours and fonts."""
    objects = ["$null", {**value, "$class": UID(2 + len(more))}, *more, {"$classname": kind, "$classes": [kind, "NSObject"]}]
    return plistlib.dumps({"$version": 100000, "$archiver": "NSKeyedArchiver", "$top": {"root": UID(1)}, "$objects": objects},
                          fmt=plistlib.FMT_BINARY)


def color(text):
    parts = " ".join(f"{int(text[i:i + 2], 16) / 255:.6f}" for i in (1, 3, 5))
    return archive({"NSRGB": parts.encode() + b"\0", "NSColorSpace": 2}, kind="NSColor")


name, background, foreground, cursor, selection, *ansi = sys.argv[1:]
profile = {
    "name": name, "type": "Window Settings", "ProfileCurrentVersion": 2.07,
    "BackgroundColor": color(background), "TextColor": color(foreground), "TextBoldColor": color(foreground),
    "CursorColor": color(cursor), "SelectionColor": color(selection),
    "Font": archive({"NSSize": 14.0, "NSfFlags": 16, "NSName": UID(2)}, "JetBrainsMonoNF-Regular", kind="NSFont"),
    "FontAntialias": True, "FontHeightSpacing": 1.1, "FontWidthSpacing": 1.0, "UseBrightBold": False,
    "CursorType": 2, "CursorBlink": True, "TerminalType": "xterm-256color", "columnCount": 120, "rowCount": 34,
}
for number, value in enumerate(ansi):
    profile[f"ANSI{'Bright' if number > 7 else ''}{NAMES[number % 8]}Color"] = color(value)
plistlib.dump(profile, sys.stdout.buffer)
