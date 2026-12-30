"""Gadgets without network and without the real computer: python3 tests/test_gadgets.py"""
import contextlib
import datetime
import io
import json
import os
import re
import sys
import tempfile
import time
import unittest
from pathlib import Path

HOME = tempfile.TemporaryDirectory()
for name in ("CONFIG", "STATE", "CACHE"):
    os.environ[f"XDG_{name}_HOME"] = str(Path(HOME.name) / name.lower())
os.environ["NOCTRA_LANG"] = "en"
os.environ["DBUS_SESSION_BUS_ADDRESS"] = "disabled:"
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "gadgets"))
import noctra_gadgets as g  # noqa: E402
import scene  # noqa: E402
import sensors  # noqa: E402

RUN = sensors.run
HOURS = [f"2026-12-{day}T{hour:02d}:00" for day in (30, 31) for hour in range(24)]
ANSWER = {"current": {"time": "2026-12-30T15:15", "temperature_2m": -0.4, "apparent_temperature": -4, "relative_humidity_2m": 80,
                      "weather_code": 73, "wind_speed_10m": 12, "is_day": 1},
          "hourly": {"time": HOURS, "temperature_2m": list(range(48)), "precipitation_probability": [30] * 47 + [None]},
          "daily": {"time": ["2026-12-30", "2026-12-31"], "weather_code": [73, 0], "temperature_2m_max": [1, 2], "temperature_2m_min": [-3, -2],
                    "sunrise": ["2026-12-30T08:17"] * 2, "sunset": ["2026-12-30T16:00"] * 2}}


def plain(text):
    return re.sub(r"\x1b\[[0-9;]*m", "", text)


class Gadgets(unittest.TestCase):
    def setUp(self):
        sensors.SETTINGS.unlink(missing_ok=True)
        for file in sensors.CACHE.glob("*"):
            file.unlink()
        for file in (sensors.FOCUS, sensors.TODO):
            file.unlink(missing_ok=True)
        g.CONF = {}
        self.background, self.asked = [], []
        sensors.run = RUN
        sensors._background = lambda *a: self.background.append(a)
        sensors._get = lambda address: self.asked.append(address) or json.loads(json.dumps(ANSWER))

    def place(self, text="52.52;13.41;Berlin"):
        sensors.setting("weather_place", text)
        g.CONF = sensors.settings()

    def test_no_city_no_request(self):
        self.assertIsNone(sensors.refresh("weather"))
        data = g.Data()
        data.once(["weather"], True)
        self.assertEqual(self.asked, [])

    def test_weather(self):
        self.place()
        now = sensors.cached("weather", 1800, True)
        self.assertEqual((now["code"], now["hours"][0], len(now["hours"]), now["rain"][-1]), (73, 15, 24, 30))
        self.assertIn("latitude=52.52&", self.asked[0])
        self.assertNotIn("Berlin", self.asked[0])
        sensors.cached("weather", 1800, True)
        self.assertEqual(len(self.asked), 1)
        self.assertEqual(g.sky(73)[2], "snow")
        data = g.Data()
        data.value["weather"] = now
        text = "\n".join(map(plain, g.card_weather(data, 40)))
        self.assertIn("Open-Meteo.com", text)
        self.assertIn("feels like -4°C", text)
        self.assertEqual(g.degrees(-0.4), "0°C")

    def test_weather_of_another_city_or_day_is_not_shown(self):
        self.place()
        sensors.cached("weather", 1800, True)
        self.place("48.14;11.58;Munich")
        self.assertIsNone(sensors.cached("weather", 1800, False))
        self.assertEqual(self.background, [("refresh", "weather")])
        self.place()
        file = sensors.CACHE / "weather.json"
        file.write_text(json.dumps({**json.loads(file.read_text()), "time": time.time() - 4 * 3600}))
        self.assertIsNone(sensors.cached("weather", 1800, False))

    def test_offline_keeps_the_last_weather_and_waits(self):
        self.place()
        sensors.cached("weather", 1800, True)
        file = sensors.CACHE / "weather.json"
        file.write_text(json.dumps({**json.loads(file.read_text()), "tried": time.time() - 3600}))

        def fail(address):
            self.asked.append(address)
            raise OSError
        sensors._get = fail
        self.assertEqual(sensors.cached("weather", 1800, True)["code"], 73)
        sensors.cached("weather", 1800, True)
        self.assertEqual(len(self.asked), 2)

    def test_strange_answers(self):
        self.place()
        for answer in ({}, [], {"current": 5}, {**ANSWER, "daily": None}):
            sensors._get = lambda address, answer=answer: answer
            self.assertIsNone(sensors._weather())
            if answer:
                with self.assertRaises(OSError) if not isinstance(answer, dict) else self.subTest():
                    sensors.places("x", "en")
        sensors._get = lambda address: {"results": [{"latitude": 1.23456, "longitude": 2, "name": "A\x1b[31m\nB", "country": "C"}]}
        self.assertEqual(sensors.places("x", "en"), [[1.23, 2.0, "A[31mB", "C"]])
        self.assertIsNone(sensors._place({"weather_place": "100;0;x"}))
        self.assertIsNone(sensors._place({"weather_place": "nonsense"}))

    def test_switches(self):
        self.assertNotIn("github", sensors.enabled())
        sensors.switch(["cpu", "cat"], False)
        sensors.switch(["github"], True)
        self.assertEqual(sensors.settings()["gadgets_set"], "-cpu,-cat,+github")
        self.assertNotIn("cpu", sensors.enabled())
        sensors.switch(["cpu", "cat"], True)
        sensors.switch(["github"], False)
        self.assertEqual(sensors.settings()["gadgets_set"], "")
        sensors.setting("gadgets", "off")
        self.assertEqual(sensors.enabled(), [])
        self.assertEqual(sensors.enabled({"gadgets_set": "+nonsense,x"}), [n for n, on in sensors.GADGETS.items() if on])

    def test_a_gadget_that_is_off_reads_nothing(self):
        sensors.switch([n for n in sensors.GADGETS if n != "memory"], False)
        g.CONF = sensors.settings()
        data = g.Data()
        data.fetch = lambda name, wait: self.asked.append(name)
        data.once(data.EVERY)
        self.assertEqual(self.asked, ["memory"])

    def test_looking_at_a_gadget_asks_nobody(self):
        sensors.switch(["weather"], False)
        self.place()
        sensors.run = lambda *command, **_: self.asked.append(command)
        for name in ("github", "weather", "all"):
            with contextlib.redirect_stdout(io.StringIO()):
                g.preview([name])
        self.assertEqual([a for a in self.asked if "open-meteo" in str(a) or "gh" in a], [])

    def test_the_file_with_tasks_belongs_to_the_user(self):
        long = "x" * 303
        sensors.write(sensors.TODO, f"one\n\n    indented 👨\u200d👩\u200d👧\n{long}")
        sensors.todo_add("last")
        self.assertEqual(sensors.todo_done(1), "one")
        self.assertEqual(sensors.read(sensors.TODO), f"\n    indented 👨\u200d👩\u200d👧\n{long}\nlast\n")
        self.assertIsNone(sensors.todo_done(9))
        real = sensors.STATE / "dotfiles.txt"
        sensors.TODO.write_bytes(b"\xff\xfe\ntwo\nthree\n")
        place = sensors.todos().index("two") + 1
        self.assertEqual(sensors.todo_done(place), "two")
        real.write_bytes(b"one\r\ncaf\xe9\r\nthree\r\n")
        sensors.TODO.unlink()
        sensors.TODO.symlink_to(real)
        sensors.todo_done(1)
        self.assertTrue(sensors.TODO.is_symlink())
        self.assertEqual(real.read_bytes(), b"caf\xe9\r\nthree\r\n")
        sensors.TODO.unlink()
        sensors.write(sensors.TODO, "x\n")
        self.assertEqual(sensors.TODO.stat().st_mode & 0o777, 0o600)

    def test_text_for_tmux(self):
        self.assertTrue(g.tmux_paint("fg", "#(rm -rf ~) #[x]").endswith("##(rm -rf ~) ##[x]"))
        self.assertEqual(sensors.clean("a\x1b]0;x\x07\u202eb\nc"), "a]0;xbc")

    def test_lines_fit(self):
        data = g.Data()
        data.rates.cpu, data.rates.net = 0.97, [5e6, 100]
        data.value = {"memory": [9, 10, 0, 0], "battery": [9, "left", 1.5], "media": [True, "日本の歌 " * 9, "x", 1, 2], "disk": [["/", 95, 100, 5]]}
        for room in range(5, 150):
            text = "  ".join(g.line(g.BAR, data, room, g.short, lambda color, text: text))
            self.assertLessEqual(g.width(text), room)
        self.assertIn("95%", text)
        self.assertIn(scene.face("tired"), text)

    def test_cards_fit(self):
        self.place()
        sensors.setting("world_zones", "Asia/Tokyo,Not/There,America/New_York")
        g.CONF = sensors.settings()
        sensors.todo_add("日本語のとても長い仕事 " * 5)
        data = g.Data()
        data.rates.cpu, data.rates.cores, data.rates.net = 0.5, [0.1, 1.0] * 32, [1, 2]
        data.value = {"weather": sensors.cached("weather", 1800, True), "memory": [5e9, 1e10, 1, 2], "gpu": [0.5, "RTX", 1, 2], "battery": [80, "charging", 0.5],
                      "disk": [["/", 95, 100, 5], ["~", 1, 0.0001, 5]], "media": [False, "x" * 99, "y", 5, 0], "top": [[300.0, 5e9, "日" * 40]],
                      "git": {str(datetime.date.today()): 3}, "containers": [["n" * 60, "i", "Up 3 minutes (healthy)"]],
                      "github": {"review": [[1, "t" * 80, "r"]], "mine": []}, "temperature": 50}
        for w in (24, 35, 60, 100):
            for name, card in g.CARDS.items():
                for row in g.frame(name, card(data, w) or [], w + 4):  # The world clock is missing where the system has no time zones.
                    self.assertEqual(g.width(row), w + 4, (name, w, plain(row)))

    def test_dashboard_in_every_size(self):
        board = g.Dashboard()
        board.data.on = sensors.enabled()
        for w, h in ((1, 1), (10, 4), (26, 10), (41, 24), (80, 24), (200, 60)):
            for board.edit in (None, 0, len(board.names) - 1):
                lines = board.view(w, h)
                self.assertGreaterEqual(len(lines), h)
                if w >= 40:
                    self.assertLessEqual(max(map(g.width, lines)), w)
        board.edit = 2
        board.key(" ")
        self.assertNotIn(board.names[2], sensors.enabled())
        board.key("\x1b")
        self.assertTrue(board.key("e"))
        board.key("q")
        self.assertFalse(board.key("q"))

    def test_answers_of_the_terminal_are_no_keys(self):
        answer = "\x1bP>|foot(1.29.0)\x1b\\\x1b[?62;4;52c"
        self.assertEqual([k for k in g.split_keys(answer + "q")[0] if len(k) == 1], ["q"])
        for cut in range(2, len(answer)):
            keys, rest = g.split_keys(answer[:cut])
            more, rest = g.split_keys(rest + answer[cut:] + "j")
            self.assertEqual(([k for k in keys + more if len(k) == 1], rest), (["j"], ""), cut)
        self.assertEqual(g.split_keys("\x1b"), (["\x1b"], ""))
        self.assertEqual(g.split_keys("\x1b[Ak\x1bOBe \x1bx"), (["\x1b[A", "k", "\x1bOB", "e", " ", "\x1bx"], ""))
        # Alt+Shift+P looks like the start of an answer. Nothing after it may get lost, and Ctrl+C always counts.
        self.assertEqual(g.split_keys(g.split_keys("\x1bP")[1] + "q"), (["\x1bP", "q"], ""))
        self.assertIn("\x03", g.split_keys("\x1bP>|foot(\x03")[0])
        g.terminal = lambda: "kitty " + "9" * 5000
        g.finest()

    def test_mood(self):
        self.assertEqual(scene.mood(0.9, 12), "run")
        self.assertEqual(scene.mood(0.9, 12, focus=True), "work")
        self.assertEqual(scene.mood(0.0, 12, playing=True), "dance")
        self.assertEqual(scene.mood(0.0, 3), "sleep")
        self.assertEqual(scene.mood(0.0, 12, [9, "left", None]), "tired")
        self.assertEqual(scene.mood(0.0, 12, [9, "charging", None], happy=True), "happy")

    def test_every_picture(self):
        for sky in (None, "clear", "clouds", "fog", "rain", "snow", "storm", "season"):
            for cat in (None, "sit", "walk", "run", "sleep", "tired", "dance", "happy", "work"):
                for w, h, moment in ((70, 11, 3.0), (20, 3, 99.9), (300, 60, 0.0)):
                    if w == 300 and cat != "sit":
                        continue
                    view = scene.Scene(g.PALETTE, w, h, fine={70: "octant", 20: "quadrant"}.get(w, ""))
                    season = ("spring", "summer", "autumn", "winter")[int(moment) % 4]
                    lines = view.draw(moment, sky, cat, 0.7, 12 if w == 70 else 23, season)
                    self.assertEqual({g.width(line) for line in lines}, {w})
                    self.assertEqual(len(lines), h)

    def test_fine_or_economical(self):
        for name, best in (("vte(8403)", "octant"), ("xterm-256color vte(7600)", "quadrant"), ("kitty(0.46.2)", "octant"), ("kitty(0.32.2)", "quadrant"),
                           ("foot(1.29.0)", "octant"), ("foot(1.16.2)", "quadrant"), ("ghostty 1.2.0", "octant"), ("ghostty 1.1.3", "quadrant"),
                           ("xterm-kitty", "quadrant"), ("iterm2 3.6", "quadrant"), ("", "quadrant")):
            g.terminal = lambda name=name: name
            os.environ.pop("TMUX", None)
            self.assertEqual(g.finest(), best)
        self.assertFalse(g.fine_wanted([50, "left", None]))
        self.assertTrue(g.fine_wanted([50, "charging", None]))
        g.CONF = {"gadgets_quality": "high"}
        self.assertTrue(g.fine_wanted([50, "left", None]))
        g.CONF = {"gadgets_quality": "eco"}
        self.assertFalse(g.fine_wanted(None))
        self.assertEqual((len(set(scene.OCTANTS)), scene.OCTANTS[0b1111], scene.OCTANTS[0b10101010]), (256, "▀", "▐"))

    def test_seasons(self):
        self.assertEqual(g.season(datetime.datetime(2026, 1, 5)), "winter")
        g.CONF = {"weather_place": "-33.87;151.21;Sydney"}
        self.assertEqual(g.season(datetime.datetime(2026, 1, 5)), "summer")
        self.assertEqual(g.season(datetime.datetime(2026, 7, 5)), "winter")

    def test_focus(self):
        sensors.focus_start(25)
        end = sensors.load(sensors.FOCUS, {})["end"]
        self.assertEqual(self.background, [("focus-wait", str(end))])
        self.assertTrue(sensors.focus()[0])
        self.assertTrue(sensors.focus_stop())
        self.assertFalse(sensors.focus_stop())
        told = []
        sensors.run = lambda *command, **_: told.append(command)
        sensors.focus_wait(end - 25 * 60 + 0.1, "x")  # Stopped in the meantime.
        self.assertEqual((told, sensors.focus()), ([], (None, 0)))

    def test_cat_is_happy_about_a_commit(self):
        land, today = g.Landscape(g.Data()), str(datetime.date.today())
        for days, happy in ((None, False), ({}, False), ({today: 1}, True)):
            land.data.value["git"] = days
            land.watch()
            self.assertEqual(land.happy_until > time.time(), happy)

    def test_broken_files(self):
        sensors.CACHE.mkdir(parents=True, exist_ok=True)
        self.place()
        (sensors.CACHE / "weather.json").write_text('{"time": "x", "tried": [], "key": "52.52;13.41;Berlin", "value": 5}')
        self.assertIsNone(sensors.cached("weather", 1800, False))
        data = g.Data()
        data.value["weather"], data.value["memory"] = 5, {"x": 1}
        self.assertEqual(len(g.line(g.WELCOME, data, 100, g.long, lambda c, text: text)), 1)
        for text in ("", "[]", '{"time": "x"}', '{"time": %f, "ticks": [[1]], "net": 5, "history": []}' % time.time()):
            (sensors.CACHE / "rates.json").write_text(text)
            rates = sensors.Rates()
            rates.update()
            rates.update()
            self.assertIsNotNone(rates.cpu)
        sensors.write(sensors.FOCUS, '{"end": "x", "done": 5}')
        self.assertEqual(sensors.focus(), (None, 0))


if __name__ == "__main__":
    unittest.main()
