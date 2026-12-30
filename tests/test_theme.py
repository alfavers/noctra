"""Themes of the user: colours, contrast, files and the assistant."""
import contextlib
import io
import os
import random
import re
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
HOME = tempfile.TemporaryDirectory()
os.environ.update(HOME=HOME.name, NOCTRA_LANG="en")
for name in ("XDG_CONFIG_HOME", "XDG_CACHE_HOME", "XDG_STATE_HOME", "NOCTRA_THEME_RESULT"):
    os.environ.pop(name, None)
sys.dont_write_bytecode = True
sys.path[:0] = [str(ROOT / "agent"), str(ROOT / "gadgets")]
import noctra_theme as theme  # noqa: E402
import noctra_themeview as view  # noqa: E402
from noctra_agent import AgentError  # noqa: E402

DRACULA = "background #282a36\nforeground #f8f8f2\n# a comment\ncolor1 #ff5555\ncolor4 #bd93f9\ncolor5   #ff79c6\ncolor8 #6272a4\nselection_background #44475a\nfont_size 12\n"


class Base(unittest.TestCase):
    def setUp(self):
        for file in theme.OWN.glob("*") if theme.OWN.is_dir() else ():
            file.unlink()

    def run_it(self, *arguments):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = theme.main(list(arguments))
        return code, out.getvalue()


class Colours(Base):
    def test_known_values(self):
        self.assertAlmostEqual(theme.contrast("#ffffff", "#000000"), 21)
        self.assertAlmostEqual(theme.contrast("#777777", "#ffffff"), 4.48, 2)
        light, strength, hue = theme.lch("#ff0000")
        self.assertAlmostEqual(light, 0.628, 2)
        self.assertAlmostEqual(strength, 0.2577, 2)
        self.assertAlmostEqual(hue, 29.2, 0)

    def test_there_and_back(self):
        chance = random.Random(1)
        for _ in range(300):
            one = "#%06x" % chance.randrange(1 << 24)
            other = theme.color(*theme.lch(one))
            self.assertLessEqual(max(abs(int(one[i:i + 2], 16) - int(other[i:i + 2], 16)) for i in (1, 3, 5)), 2, (one, other))

    def test_themes_of_noctra_pass(self):
        for file in (ROOT / "themes").glob("*.sh"):
            _, palette = theme.parse(file.read_text("utf-8"))
            self.assertEqual(theme.failures(palette, file.stem.startswith("contrast")), [], file.stem)

    def test_every_made_theme_is_readable(self):
        chance = random.Random(2)
        for _ in range(25):
            for kind in ("dark", "light"):
                ground = theme.color(chance.uniform(0.12, 0.26) if kind == "dark" else chance.uniform(0.93, 1), chance.uniform(0, 0.04), chance.uniform(0, 360))
                for high in (False, True):
                    accent = theme.reach("#%06x" % chance.randrange(1 << 24), [(ground, 7 if high else 4.5)])
                    palette = theme.derive(kind, ground, accent, chance.choice(list(theme.VIVID)), high)
                    self.assertEqual([one for one in theme.failures(palette, high) if one != "ACCENT"], [], palette)
                    self.assertEqual((palette["BG"], palette["ACCENT"]), (ground, accent))

    def test_the_repair_always_works(self):
        chance = random.Random(3)
        for _ in range(25):
            palette = {name: "#%06x" % chance.randrange(1 << 24) for name in theme.KEYS}
            for high in (False, True):
                self.assertEqual(theme.failures(theme.repaired(palette, high), high), [])
        good = theme.derive("dark", "#10141f", "#5fd0b8")
        self.assertEqual(theme.repaired(good), good)


class Files(Base):
    def test_written_and_read(self):
        palette = theme.derive("light", "#fafaff", "#6a3fc4")
        theme.write("mine", "light", palette)
        self.assertEqual(theme.read("mine"), ("light", palette))
        self.assertIn("mine", theme.available())
        self.assertEqual([one.name for one in theme.OWN.iterdir()], ["mine.theme"])

    def test_names(self):
        for name in ("a", "mein-thema", "x2"):
            self.assertEqual(theme.wanted_name(name), name)
        for name in ("", "Ä", "../x", "a/b", "-a", "2x", "night", "auto", "new", "a" * 25, "a b", "a\n"):
            self.assertRaises(AgentError, theme.wanted_name, name)

    def test_a_broken_file_is_no_crash(self):
        theme.OWN.mkdir(parents=True, exist_ok=True)
        (theme.OWN / "half.theme").write_text("BG=#101010  # mine\nRED=$(touch x)\nBLUE=red\nACCENT=$NOPE\nFG=#1234567\nGREEN=#00ff00 PINK=#ff0000\n")
        kind, palette = theme.read("half")
        self.assertEqual((kind, palette["BG"], palette["GREEN"], palette["PINK"]), ("dark", "#101010", "#00ff00", theme.read("night")[1]["PINK"]))
        (theme.OWN / "night.theme").write_text("BG=#ffffff\n")
        self.assertEqual(theme.read("night")[1]["BG"], "#0f111a")
        self.assertTrue(all(re.fullmatch("#[0-9a-f]{6}", value) for value in palette.values()))
        (theme.OWN / "empty.theme").write_bytes(b"\xff\0")
        self.assertRaises(AgentError, theme.read, "empty")

    def test_a_link_stays_a_link(self):
        theme.OWN.mkdir(parents=True, exist_ok=True)
        real = Path(HOME.name) / "real.theme"
        real.write_text("BG=#101010\nFG=#202020\n")
        (theme.OWN / "linked.theme").symlink_to(real)
        self.run_it("check", "linked", "--fix")
        self.assertTrue((theme.OWN / "linked.theme").is_symlink())
        self.assertIn("RED=#", real.read_text())

    def test_endless_lines(self):
        import time
        started = time.monotonic()
        for name in ("background", "color1", "palette = 1", "BG="):
            self.assertRaises(AgentError, theme.foreign, name + " " * 290_000 + "x")
        self.assertLess(time.monotonic() - started, 2)

    def test_other_terminals(self):
        kind, palette = theme.foreign(DRACULA)
        self.assertEqual((kind, palette["BG"], palette["RED"], palette["ACCENT"], palette["BG_SEL"]), ("dark", "#282a36", "#ff5555", "#ff79c6", "#44475a"))
        ghostty = "background = 282a36\nforeground = #f8f8f2\npalette = 1=#ff5555\npalette = 8=#6272a4\nselection-background = #ffffff\n"
        palette = theme.foreign(ghostty)[1]
        self.assertEqual((palette["RED"], palette["MUTED"]), ("#ff5555", "#6272a4"))
        self.assertNotEqual(palette["BG_SEL"], "#ffffff")
        palette = theme.foreign('{"name": "x", "background": "#FAFAFA", "foreground": "#222222", "red": "#aa0000", "brightBlack": "#777777", "purple": 3}')
        self.assertEqual((palette[0], palette[1]["BG"], palette[1]["RED"], palette[1]["MUTED"]), ("light", "#fafafa", "#aa0000", "#777777"))
        for text in ("", "hello", "[1]", "{}", "[" * 100_000, "background blue"):
            self.assertRaises(AgentError, theme.foreign, text)

    def test_commands(self):
        result = Path(HOME.name) / "result"
        with mock.patch.dict(os.environ, NOCTRA_THEME_RESULT=str(result)):
            self.assertEqual(self.run_it("new", "sea", "--background", "#0a1a20", "--accent", "f96")[0], 0)
            self.assertEqual(result.read_text(), "sea\n")
            self.assertEqual(theme.read("sea")[1]["ACCENT"], "#ff9966")
            self.assertRaisesRegex(AgentError, "edit sea", self.run_it, "new", "sea", "--background", "#000000", "--accent", "#ffffff")
            file = Path(HOME.name) / "My Dracula!.conf"
            file.write_text(DRACULA)
            code, out = self.run_it("import", str(file))
            self.assertEqual((code, result.read_text()), (3, "my-dracula\n"))
            self.assertRegex(out, r"Comment +#6272a4 +3[.,]0:1  ✗")
            self.assertEqual(self.run_it("check", "my-dracula")[0], 3)
            self.assertEqual(self.run_it("check", "my-dracula", "--fix")[0], 0)
            self.assertEqual(self.run_it("check", "my-dracula")[0], 0)
            self.assertEqual(theme.read("my-dracula")[1]["RED"], "#ff5555")
        # Colours that nobody could read are made to fit, also without questions.
        self.assertEqual(self.run_it("new", "grey", "--background", "#777777", "--accent", "#777777")[0], 0)
        self.assertEqual(self.run_it("check", "grey")[0], 0)
        self.assertIn("#777777", self.run_it("new", "grey2", "--background", "#777777", "--accent", "#777777")[1])
        self.assertRaises(AgentError, self.run_it, "new", "x", "--background", "#0a1a20", "--accent", "#ffffff", "--light")
        for wrong in (("check", "night", "--fix"), ("check", "nope"), ("import", "/nope"), ("new", "x", "--background", "blue"), ("edit",), ("check",), ("what",), ("new", "--what")):
            self.assertRaises(AgentError, self.run_it, *wrong)
        self.assertEqual(self.run_it("check", "night")[0], 0)


class Assistant(Base):
    def start(self, name="", **more):
        state = view.State()
        state.start(None, None, None)
        state.name = name
        return view.View(state, **more)

    def press(self, one, *keys):
        for key in keys:
            if not one.key(key):
                return False
        return True

    def go(self, one, name):
        one.spot = view.ROWS.index(name)

    def test_it_fits_every_window_and_language(self):
        import noctra_agent
        import noctra_gadgets as look
        for code in ("en", "de", "fr", "es", "it", "pt", "tr"):
            texts = look.load_texts(code)
            with mock.patch.dict(look.TEXTS, texts), mock.patch.dict(getattr(noctra_agent, "TEXTS", {}), texts):
                one = self.start()
                for w, h in ((30, 7), (60, 12), (80, 24), (130, 40)):
                    lines = one.view(w, h)
                    self.assertLessEqual(len(lines), h)
                    self.assertTrue(all(view.width(line) <= w for line in lines), (code, w, [view.width(line) for line in lines]))
                self.assertEqual(len(view.theme.names()), len(theme.KEYS))

    def test_change_undo_and_save(self):
        one = self.start()
        before = one.state.values()
        self.go(one, "ACCENT")
        self.press(one, "\x1b[C", "\x1b[C", "+", ">")
        self.assertNotEqual(one.state.values(), before)
        self.press(one, "u", "u", "u", "u", "u")
        self.assertEqual(one.state.values(), before)
        self.press(one, "s", *"my sea")
        self.assertFalse(one.key("\r"))
        self.assertEqual((one.done, theme.read("my-sea")), ("my-sea", ("dark", one.state.palette())))
        # The name is taken now.
        other = self.start()
        self.assertTrue(self.press(other, "s", *"my-sea", "\r"))
        self.assertIn("edit my-sea", other.note[1])
        self.assertFalse(self.start("my-sea", same=True).key("s"))

    def test_a_wrong_name_can_be_corrected(self):
        one = self.start()
        self.press(one, "s", *"sea!", "\r")
        self.assertEqual(one.prompt, ("name", "sea!"))
        self.assertIn("sea!", one.view(80, 24)[-2])
        self.press(one, "\x7f")
        self.assertFalse(one.key("\r"))
        self.assertEqual(one.done, "sea")

    def test_opening_changes_nothing(self):
        palette = {**theme.read("night")[1], "ACCENT": "#333333"}
        state = view.State()
        state.take("dark", palette)
        state.start(None, None, None)
        self.assertEqual(state.palette(), palette)

    def test_bad_colours_are_noticed_and_repaired(self):
        one = self.start("dim")
        self.go(one, "MUTED")
        self.press(one, "\r", *"#333333", "\r")
        self.assertIn("1 hard to read", view.look.cut(one.view(100, 24)[0], 9999))
        self.assertIn("f repair", one.view(60, 24)[-1])
        self.assertTrue(one.key("s"))
        self.assertFalse((theme.OWN / "dim.theme").exists())
        self.press(one, "f")
        self.assertEqual(theme.failures(one.state.palette()), [])
        self.assertFalse(one.key("s"))
        self.press(one := self.start("dim2"), "\x1b[B")
        self.go(one, "MUTED")
        self.press(one, "\r", *"#333333", "\r", "s")
        self.assertFalse(one.key("s"))  # Whoever insists gets it.

    def test_light_dark_and_dice(self):
        one = self.start()
        self.press(one, "\x1b[C")
        self.assertEqual((one.state.kind, theme.kind_of(one.state.ground)), ("light", "light"))
        for key in ("z", "z", "\x1b[C", "z", "z"):
            self.press(one, key)
            self.assertEqual(theme.failures(one.state.palette(), one.state.high), [])
        self.go(one, "BG")
        self.press(one, "\r", *"#ffffff", "\r")
        self.assertEqual((one.state.kind, theme.failures(one.state.palette())), ("light", []))
        self.go(one, "high")
        self.press(one, " ")
        self.assertTrue(one.state.high)

    def test_leaving(self):
        one = self.start()
        self.assertFalse(one.key("q"))
        self.press(one, "z")
        self.assertTrue(one.key("q"))
        self.assertTrue(one.key("\x1b[B"))
        self.assertTrue(one.key("q"))
        self.assertFalse(one.key("q"))

    def test_any_key_is_safe(self):
        chance = random.Random(4)
        one = self.start("any")
        keys = ["\x1b[A", "\x1b[B", "\x1b[C", "\x1b[D", "\r", "\x7f", "+", "-", "<", ">", "u", "z", "f", "a", "#", "9", " ", "\t", "\x1b", "ü", "\x1b[99~"]
        for _ in range(400):
            one.key(chance.choice(keys))
            one.view(80, 24)


if __name__ == "__main__":
    unittest.main()
