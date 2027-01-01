"""The scenes without a terminal: python3 tests/test_worlds.py"""
import contextlib
import fcntl
import io
import os
import pty
import re
import select
import struct
import subprocess
import sys
import tempfile
import termios
import time
import unittest
import unittest.mock
from pathlib import Path

HOME = tempfile.TemporaryDirectory()
for name in ("CONFIG", "STATE", "CACHE"):
    os.environ[f"XDG_{name}_HOME"] = str(Path(HOME.name) / name.lower())
os.environ["NOCTRA_LANG"] = "en"
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "gadgets"))
import noctra_gadgets as g  # noqa: E402
import worlds  # noqa: E402


class Worlds(unittest.TestCase):
    def play(self, name, w, h, count=40):
        world = worlds.WORLDS[name](w, h)
        for i in range(count):
            world.now += 0.05
            world.step(0.05 if i % 7 else 0.12)
            if i % 3 == 0:
                world.move(world.random.randrange(w), world.random.randrange(h))
            if i % 9 == 0:
                world.press(world.random.choice((0, w - 1, w // 2)), world.random.choice((0, h - 1, h // 2)))
            world.draw()
            self.assertEqual(len(world.points), w * h, (name, w, h, i))
        self.assertTrue(all(isinstance(one, int) and 0 <= one <= 0xffffff for one in world.points), (name, w, h))
        self.assertTrue(all(0 <= one < w * h // 2 for one in world.marks))
        return world

    def test_every_scene_in_every_size(self):
        for name in worlds.WORLDS:
            for w, h in ((8, 8), (9, 40), (120, 8), (61, 47)):
                self.play(name, w, h)

    def test_a_scene_moves_and_answers(self):
        for name in worlds.WORLDS:
            world = self.play(name, 60, 40, 20)
            before = (world.points[:], dict(world.marks))
            for _ in range(5):
                world.now += 0.05
                world.step(0.05)
            world.draw()
            self.assertNotEqual(before, (world.points, world.marks), name)
        pond = worlds.Pond(60, 40)
        pond.rain = 99
        pond.draw()
        quiet = pond.points[:]
        pond.move(10, 10)
        pond.move(20, 15)
        pond.step(0.05)
        self.assertGreater(max(map(abs, pond.a)), 1)
        pond.draw()
        self.assertNotEqual(quiet, pond.points)

    def test_light_themes_keep_the_night(self):
        with unittest.mock.patch.dict(g.PALETTE, bg="#ffffff"):
            self.assertLess(sum(worlds.dark("bg")), 151)
            self.play("aurora", 40, 30, 5)

    def stage(self, name, w, h, **more):
        stage = worlds.Stage(name, **more)
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            stage.resize(w, h)
            stage.advance(0.05)
            stage.world.draw()
            stage.paint()
        return stage, out.getvalue()

    def test_the_picture_fills_the_window(self):
        for name in worlds.WORLDS:
            for w, h in ((1, 1), (20, 3), (81, 25), (241, 60)):
                stage, out = self.stage(name, w, h)
                text = re.sub(r"\x1b\[[0-9;?]*[A-Za-z]", "", out)
                self.assertEqual((len(stage.shown), len(text)), (w * h, w * h), (name, w, h))
                self.assertEqual(g.width(text), w * h)
                places = [tuple(map(int, one)) for one in re.findall(r"\x1b\[(\d+);(\d+)H", out)]
                self.assertTrue(all(y <= h and x <= w for y, x in places))
        # Nothing new, nothing to draw.
        again = io.StringIO()
        with contextlib.redirect_stdout(again):
            stage.label = 0
            stage.paint()
            again.truncate(0)
            stage.paint()
        self.assertEqual(again.getvalue().strip("\0"), "")

    def test_keys_and_mouse(self):
        stage, _ = self.stage("pond", 80, 24)
        self.assertFalse(stage.key("q") or stage.key("\x1b") or stage.key("\x03"))
        for key, name in (("\x1b[C", "space"), ("\x1b[D", "pond"), ("\x1b[D", "code"), ("3", "fire"), ("9", "fire"), ("0", "fire"), ("²", "fire")):
            self.assertTrue(stage.key(key), key)
            self.assertEqual(stage.name, name)
        stage, _ = self.stage("fireworks", 80, 24)
        count = len(stage.world.rockets)
        for event in ((0, 200, 5, True), (64, 5, 5, True), (0, 5, 5, False), (35, 5, 5, True)):
            stage.mouse(*event)
        self.assertEqual(len(stage.world.rockets), count)
        stage.mouse(0, 5, 5, True)
        self.assertEqual(len(stage.world.rockets), count + 1)

    def test_called_wrongly(self):
        for words in (["what"], ["pond", "fire"], ["--saver", "what"], []):
            with contextlib.redirect_stderr(io.StringIO()) as err, contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(worlds.command(words), 2)
            self.assertIn("Usage", err.getvalue())
        with contextlib.redirect_stdout(io.StringIO()) as out:
            self.assertEqual(worlds.command(["list"]), 0)
        self.assertEqual(len(out.getvalue().splitlines()), 6)


class Terminal(unittest.TestCase):
    """A terminal that is slow to obey: it still reports the mouse for a while after that was switched off."""

    def play(self, arguments, mouse, keys=()):
        """Returns what was left for the shell, and how long the scene ran."""
        master, slave = pty.openpty()
        fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 20, 60, 0, 0))
        script = str(Path(worlds.__file__).with_name("noctra_gadgets.py"))
        start, on, off, seen, keys = time.monotonic(), False, None, b"", list(keys)
        child = subprocess.Popen([sys.executable, script, "scene", *arguments], stdin=slave, stdout=slave, stderr=slave)
        try:
            while child.poll() is None and time.monotonic() - start < 8:
                now = time.monotonic()
                if select.select([master], [], [], 0.005)[0]:
                    seen = seen[-100:] + os.read(master, 65536)
                on = on or b"\x1b[?1003h" in seen
                if off is None and b"\x1b[?1003l" in seen:
                    off = now
                if mouse and on and (off is None or off and now - off < 0.08):
                    os.write(master, b"\x1b[<35;10;5M")
                elif off and now - off >= 0.08 and b"\x1b[c" in seen:
                    os.write(master, b"\x1b[?62c")
                    off = 0
                if keys and now - start > keys[0][0]:
                    os.write(master, keys.pop(0)[1])
            took = time.monotonic() - start
            self.assertEqual(child.poll(), 0)
            time.sleep(0.05)
            quiet = termios.tcgetattr(slave)
            quiet[3] &= ~termios.ICANON
            termios.tcsetattr(slave, termios.TCSANOW, quiet)
            return os.read(slave, 4096) if select.select([slave], [], [], 0.1)[0] else b"", took
        finally:
            child.kill()
            child.wait()
            os.close(master)
            os.close(slave)

    def test_the_mouse_leaves_nothing_in_the_shell(self):
        self.assertEqual(self.play(["--saver"], True)[0], b"")
        self.assertEqual(self.play(["pond"], True, [(1.5, b"q")])[0], b"")

    def test_an_event_in_two_pieces_is_no_esc(self):
        left, took = self.play(["pond"], False, [(1, b"\x1b"), (1.01, b"[<35;20;9M"), (1.5, b"\x1b\x1b[C"), (2.5, b"\x1b")])
        self.assertEqual(left, b"")
        self.assertGreater(took, 2.4)


if __name__ == "__main__":
    unittest.main()
