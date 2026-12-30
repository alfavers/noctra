"""Gadgets without network and without the real computer: python3 tests/test_gadgets.py"""
import contextlib
import datetime
import io
import json
import os
import random
import re
import sys
import tempfile
import threading
import time
import unittest
import unittest.mock
from pathlib import Path

HOME = tempfile.TemporaryDirectory()
for name in ("CONFIG", "STATE", "CACHE"):
    os.environ[f"XDG_{name}_HOME"] = str(Path(HOME.name) / name.lower())
os.environ["NOCTRA_LANG"] = "en"
os.environ["DBUS_SESSION_BUS_ADDRESS"] = "disabled:"
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "gadgets"))
import agenda  # noqa: E402
import noctra_gadgets as g  # noqa: E402
import own  # noqa: E402
import scene  # noqa: E402
import sensors  # noqa: E402
import status  # noqa: E402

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
        for file in (sensors.FOCUS, sensors.TODO, sensors.CALENDARS, status.FILE):
            file.unlink(missing_ok=True)
        g.CONF = {}
        self.background, self.asked = [], []
        sensors.run = RUN
        sensors._background = lambda *a: self.background.append(a)
        sensors._get = lambda address: self.asked.append(address) or json.loads(json.dumps(ANSWER))

    def place(self, text="52.52;13.41;Berlin"):
        sensors.setting("weather_place", text)
        g.CONF = sensors.settings()

    # ── Appointments ─────────────────────────────────────────────────
    def ics(self, *lines):
        return "\r\n".join(("BEGIN:VCALENDAR", *lines, "END:VCALENDAR"))

    def on(self, text, low, high):
        """Start in UTC and title of everything between two days."""
        times = [datetime.datetime.fromisoformat(day).replace(tzinfo=datetime.timezone.utc).timestamp() for day in (low, high)]
        return [(datetime.datetime.fromtimestamp(event[0], datetime.timezone.utc).strftime("%m-%d %H:%M"), event[3]) for event in agenda.events(text, *times)]

    OUTLOOK = ("BEGIN:VTIMEZONE", "TZID:Our Own Time", "BEGIN:STANDARD", "DTSTART:16010101T030000", "TZOFFSETFROM:+0200", "TZOFFSETTO:+0100",
               "RRULE:FREQ=YEARLY;INTERVAL=1;BYDAY=-1SU;BYMONTH=10", "END:STANDARD", "BEGIN:DAYLIGHT", "DTSTART:16010101T020000", "TZOFFSETFROM:+0100",
               "TZOFFSETTO:+0200", "RRULE:FREQ=YEARLY;INTERVAL=1;BYDAY=-1SU;BYMONTH=3", "END:DAYLIGHT", "END:VTIMEZONE")

    def test_series_with_changes_and_a_zone_of_its_own(self):
        text = self.ics(*self.OUTLOOK, "BEGIN:VEVENT", "UID:a", "DTSTART;TZID=Our Own Time:20260302T100000", "DTEND;TZID=Our Own Time:20260302T110000",
                        "RRULE:FREQ=WEEKLY;UNTIL=20260413T080000Z;BYDAY=MO", "EXDATE;TZID=Our Own Time:20260316T100000", "SUMMARY:Jour fixe\\, lang",
                        " er Titel", "BEGIN:VALARM", "TRIGGER:-PT15M", "DESCRIPTION:x", "DURATION:PT5M", "END:VALARM", "END:VEVENT",
                        "BEGIN:VEVENT", "UID:a", "RECURRENCE-ID;TZID=Our Own Time:20260406T100000", "DTSTART;TZID=Our Own Time:20260407T150000",
                        "DURATION:PT1H", "SUMMARY:Verschoben", "END:VEVENT",
                        "BEGIN:VEVENT", "UID:b", "DTSTART:20260310T120000Z", "STATUS:CANCELLED", "SUMMARY:Abgesagt", "END:VEVENT",
                        "BEGIN:VEVENT", "UID:c", "DTSTART:kaputt", "SUMMARY:Kaputt", "END:VEVENT")
        title = "Jour fixe, langer Titel"
        # Ten o'clock on the wall is nine in winter and eight in summer time.
        self.assertEqual(self.on(text, "2026-03-01", "2026-05-01"),
                         [("03-02 09:00", title), ("03-09 09:00", title), ("03-23 09:00", title), ("03-30 08:00", title), ("04-07 13:00", "Verschoben"),
                          ("04-13 08:00", title)])

    def test_repeating(self):
        def days(rule, start="20260131T080000", low="2026-01-01", high="2027-01-01"):
            return [when[:5] for when, _ in self.on(self.ics("BEGIN:VEVENT", f"DTSTART:{start}Z", f"RRULE:{rule}", "END:VEVENT"), low, high)]
        self.assertEqual(days("FREQ=MONTHLY;COUNT=4"), ["01-31", "03-31", "05-31", "07-31"])
        self.assertEqual(days("FREQ=MONTHLY;BYDAY=-1FR;COUNT=3"), ["02-27", "03-27", "04-24"])
        self.assertEqual(days("FREQ=MONTHLY;BYDAY=MO,TU,WE,TH,FR;BYSETPOS=-1;COUNT=2"), ["02-27", "03-31"])
        self.assertEqual(days("FREQ=YEARLY;INTERVAL=4", "20040229T080000", "2020-01-01", "2029-01-01"), ["02-29"] * 3)
        self.assertEqual(days("FREQ=DAILY;INTERVAL=3", "20000101T080000", "2026-12-01", "2026-12-10"), ["12-01", "12-04", "12-07"])
        self.assertEqual(days("FREQ=HOURLY", "20260105T080000"), ["01-05"])
        self.assertEqual(days("FREQ=DAILY;INTERVAL=0;COUNT=2", "20260105T080000"), ["01-05", "01-06"])

    def test_nights_days_off_and_names_of_windows(self):
        low, high = (datetime.datetime(2026, month, 1, tzinfo=datetime.timezone.utc).timestamp() for month in (3, 5))
        text = self.ics("BEGIN:VEVENT", "DTSTART;TZID=W. Europe Standard Time:20260328T220000", "DTEND;TZID=W. Europe Standard Time:20260329T060000",
                        "RRULE:FREQ=DAILY;COUNT=4", "EXDATE;VALUE=DATE:20260330", "SUMMARY:Night", "END:VEVENT")
        found = [[datetime.datetime.fromtimestamp(at, datetime.timezone.utc).strftime("%d %H") for at in event[:2]] for event in agenda.events(text, low, high)]
        self.assertEqual(found, [["28 21", "29 04"], ["29 20", "30 04"], ["31 20", "01 04"]])

    def test_a_server_that_never_ends(self):
        import socket
        server = socket.create_server(("127.0.0.1", 0))

        def drip():
            with contextlib.suppress(OSError):
                with server.accept()[0] as client:
                    client.recv(9999)
                    client.sendall(b"HTTP/1.1 200 OK\r\n\r\n")
                    while True:
                        client.sendall(b"x")
                        time.sleep(0.05)
        threading.Thread(target=drip, daemon=True).start()
        result, begin = [], time.monotonic()
        sensors._download(f"http://127.0.0.1:{server.getsockname()[1]}/", begin + 0.7, result)
        self.assertEqual(result, [])
        self.assertLess(time.monotonic() - begin, 3)
        server.close()

    def test_half_a_calendar_is_none(self):
        import socket
        whole = self.ics("BEGIN:VEVENT", "DTSTART:20260101T080000Z", "SUMMARY:A", "END:VEVENT").encode()
        for body, count in ((whole, 1), (whole[:-30], 0)):
            with socket.create_server(("127.0.0.1", 0)) as server:
                def answer():
                    with server.accept()[0] as client:
                        client.recv(9999)
                        client.sendall(b"HTTP/1.1 200 OK\r\nContent-Length: %d\r\n\r\n" % len(whole) + body)
                worker = threading.Thread(target=answer, daemon=True)
                worker.start()
                result = []
                sensors._download(f"http://127.0.0.1:{server.getsockname()[1]}/", time.monotonic() + 5, result)
                worker.join(5)
            self.assertEqual(len(result), count)

    def test_hostile_calendars_end(self):
        begin = time.monotonic()
        dates = ",".join(f"{1970 + i // 336}{i // 28 % 12 + 1:02d}{i % 28 + 1:02d}T010000" for i in range(20000))
        with contextlib.suppress(agenda.TooSlow):
            agenda.events(self.ics("BEGIN:VTIMEZONE", "TZID:X", "BEGIN:STANDARD", "DTSTART:19700101T000000", "TZOFFSETFROM:+0100", "TZOFFSETTO:+0200",
                                   "RDATE:" + dates, "END:STANDARD", "END:VTIMEZONE", "BEGIN:VEVENT", "DTSTART;TZID=X:20260101T000000",
                                   "EXDATE;TZID=X:" + dates, "END:VEVENT"), 0, 2e9, 1)
        self.assertLess(time.monotonic() - begin, 2.5)
        many = ("BEGIN:VEVENT", "DTSTART:19000101T000000", "RRULE:FREQ=DAILY;COUNT=99999999;BYMONTH=2;BYMONTHDAY=30", "END:VEVENT") * 3000
        with self.assertRaises(agenda.TooSlow):
            agenda.events(self.ics(*many), time.time(), time.time() + 86400, 0.5)
        for text in ("", "BEGIN:VEVENT\n" * 50, "END:VEVENT\n:;=\n" * 50, self.ics("BEGIN:VEVENT", "DTSTART:20261231", "DURATION:P99999D", "RRULE:FREQ=;X", "END:VEVENT")):
            with contextlib.suppress(ValueError):
                agenda.events(text, 0, 2e9)
        self.assertLess(time.monotonic() - begin, 5)

    def test_agenda_on_screen(self):
        soon, zone = datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(minutes=40), "%Y%m%dT%H%M%SZ"
        file = Path(HOME.name) / "team.ics"
        file.write_text(self.ics("BEGIN:VEVENT", f"DTSTART:{soon.strftime(zone)}", "DURATION:PT30M", "SUMMARY:Secret\x1b[31m plan", "END:VEVENT",
                                 "BEGIN:VEVENT", f"DTSTART;VALUE=DATE:{datetime.date.today():%Y%m%d}", "SUMMARY:Birthday", "END:VEVENT"))
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            self.assertEqual(g.agenda([]), 0)
            self.assertEqual(g.agenda(["add", str(file), "Team"]), 0)
            self.assertEqual(g.agenda([]), 0)
            self.assertEqual(g.agenda(["add", "http://example.org/x.ics"]), 2)
            self.assertEqual(g.agenda(["add", str(file) + "x"]), 1)
            self.assertEqual(g.agenda(["add", " "]), 1)
            self.assertEqual(g.agenda(["add", "https://[x"]), 1)
        text = out.getvalue()
        self.assertIn("Team added, appointments in the next two weeks: 2", text)
        self.assertIn("Birthday", text)
        self.assertIn("Secret[31m plan", text)
        self.assertNotIn("\x1b", text)
        self.assertEqual(sensors.CALENDARS.stat().st_mode & 0o777, 0o600)
        data = g.Data()
        data.once(["agenda"], True)
        self.assertRegex("\n".join(map(plain, g.card_agenda(data, 40))), r"in (39|40|41) min")
        # The bar of tmux is often on a screen that others see.
        self.assertRegex(g.short("agenda", data)[2], r"^\d\d:\d\d · in \d+ min$")
        self.assertNotIn("Secret", g.long("agenda", data)[2])
        # Not reachable any more: the last state stays and says so.
        file.unlink()
        sensors.refresh("agenda")
        data.once(["agenda"], True)
        card = "\n".join(map(plain, g.card_agenda(data, 40)))
        self.assertIn("Birthday", card)
        self.assertIn("Not reachable: Team", card)
        with contextlib.redirect_stdout(out):
            self.assertEqual(g.agenda(["remove", "1"]), 0)
        self.assertFalse((sensors.CACHE / "agenda.json").exists())
        self.assertIsNone(g.card_agenda(data, 40))

    def test_the_address_of_a_calendar_stays_secret(self):
        address = "https://calendar.example.org/private-abc123/basic.ics"
        old, asked = sensors.calendar_read, []
        sensors.calendar_read = lambda a, end: asked.append(a) or self.ics()
        out = io.StringIO()
        try:
            with contextlib.redirect_stdout(out):
                self.assertEqual(g.agenda(["add", address.replace("https", "webcal")]), 0)
                self.assertEqual(g.agenda(["list"]), 0)
        finally:
            sensors.calendar_read = old
        self.assertEqual(set(asked), {address})
        self.assertIn("calendar.example.org", out.getvalue())
        self.assertNotIn("abc123", out.getvalue() + sensors.read(sensors.CACHE / "agenda.json"))
        with self.assertRaises(OSError):
            sensors._OnlySafe().redirect_request(None, None, 302, "", {}, "http://calendar.example.org/")

    # ── Websites and CI ──────────────────────────────────────────────
    def server(self, answers):
        """Answers one request after the other with these codes. None: hangs up."""
        import http.server

        class Handler(http.server.BaseHTTPRequestHandler):
            def do_GET(self):
                code = answers.pop(0) if len(answers) > 1 else answers[0]
                if code is not None:
                    self.send_response(code)
                    if code == 302:
                        self.send_header("Location", "file:///etc/passwd")
                    self.end_headers()

            def log_message(self, *_):
                pass
        web = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        threading.Thread(target=web.serve_forever, args=(0.05,), daemon=True).start()
        self.addCleanup(web.server_close)
        self.addCleanup(web.shutdown)
        return f"http://127.0.0.1:{web.server_port}/"

    def test_what_can_be_watched(self):
        for text, target in (("example.com", "https://example.com"), ("alf/noctra", "alf/noctra"), ("https://github.com/alf/noctra.git", "alf/noctra"),
                             ("localhost:3000/x", "http://localhost:3000/x"), ("http://intern:80", "http://intern:80"), ("example.com/a/b", "https://example.com/a/b"),
                             ("https://müller.example/ä", "https://müller.example/ä"), ("nonsense", None), ("ftp://example.com", None), ("", None),
                             ("https://me:secret@example.com", None), ("https://[x", None), ("https://a.b/x y", None), ("file:///etc/passwd", None),
                             ("https://example.com:99999", None), ("-x/y", None), ("a/b\nc", None)):
            self.assertEqual(status.understand(text), target, text)
        self.assertEqual(status._plain("https://müller.example:8443/ä?q=ö&a=%20"), "https://xn--mller-kva.example:8443/%C3%A4?q=%C3%B6&a=%20")

    def test_websites(self):
        for code, state in ((200, "ok"), (401, "ok"), (404, "bad"), (503, "bad"), (None, "bad"), (302, "bad")):
            self.assertEqual(status.site(self.server([code]))["state"], state, code)
        self.assertEqual(status.site("http://127.0.0.1:1/")["why"], "down")
        with unittest.mock.patch("socket.getaddrinfo", side_effect=__import__("socket").gaierror(1, "x")):
            self.assertEqual(status.site("https://example.com")["state"], "offline")

    def test_a_mac_adds_the_roots_of_the_system(self):
        import ssl
        some = "".join(ssl.DER_cert_to_PEM_cert(der) for der in ssl.create_default_context().get_ca_certs(True)[:2])
        for roots in (some, "", None, "nonsense"):
            sensors.run = lambda *a, **k: self.asked.append(a) or roots
            sensors.trusted.cache_clear()
            with unittest.mock.patch.object(sensors, "MAC", True):
                context = sensors.trusted()
            self.assertEqual((context.verify_mode, context.check_hostname), (ssl.CERT_REQUIRED, True))
        self.assertTrue(all("SystemRootCertificates" in asked[-1] for asked in self.asked))
        sensors.trusted.cache_clear()

    def test_ci(self):
        sensors.run = lambda *a, **k: self.asked.append(a) or answer
        for state, expected in (('{"state":"SUCCESS"}', "ok"), ('{"state":"ERROR"}', "bad"), ('{"state":"PENDING"}', "wait"), ("null", "none")):
            answer = '{"data":{"repository":{"defaultBranchRef":{"target":{"statusCheckRollup":%s}}}}}' % state
            self.assertEqual(status.repository("a/b")["state"], expected)
        for answer in (None, "x", "[]", '{"data":{"repository":null}}', '{"data":{"repository":{"defaultBranchRef":null}}}'):
            self.assertEqual(status.repository("a/b")["state"], "unknown")

    def test_a_change_is_told_once(self):
        states, told = {}, []
        with unittest.mock.patch.object(status, "_site_twice", lambda target: dict(states[target])), \
                unittest.mock.patch.object(status, "repository", lambda target: dict(states[target])):
            rows = [["1", "https://a.example", "A"], ["2", "x/y", "CI"]]

            def look(site, ci):
                states.update({"https://a.example": {"state": site, "why": "down", "ms": 1}, "x/y": {"state": ci, "why": f"ci_{ci}"}})
                now = status.check(rows, lambda *a: told.append(a))
                sensors.write(sensors.CACHE / "status.json", json.dumps({"value": now}))
                result, told[:] = list(told), []
                return result
            self.assertEqual(look("bad", "ok"), [])
            self.assertEqual(look("ok", "wait"), [("A", True)])
            self.assertEqual(look("offline", "unknown"), [])
            self.assertEqual(look("ok", "bad"), [("CI", False)])
            self.assertEqual(look("ok", "wait"), [])
            self.assertEqual(look("bad", "ok"), [("A", False), ("CI", True)])
            self.assertEqual(look("bad", "ok"), [])

    def test_no_connection_is_no_failure(self):
        for target, public in (("https://a.example", True), ("http://localhost:3000", False), ("http://192.168.1.2", False), ("http://nas.fritz.box", False),
                               ("http://intern:80", False), ("https://1.1.1.1", True), ("a/b", True)):
            self.assertEqual(status.is_public(target), public, target)
        down, off, fine = ({"state": state, "why": why, "ms": 1} for state, why in (("bad", "down"), ("offline", "offline"), ("ok", "200")))
        nobody = {"state": "unknown", "why": "ci_unknown"}
        for states, expected in (((off, fine, None, None), ["offline", "ok"]), ((off, down, None, None), ["offline", "bad"]), ((down, fine, None, None), ["bad", "ok"]),
                                 ((down, None, down, nobody), ["offline", "offline", "unknown"]), ((off, None, fine, None), ["bad", "ok"]),
                                 ((off, None, None, {"state": "ok", "why": "ci_ok"}), ["bad", "ok"])):
            targets = ("https://a.example", "http://localhost:1", "https://b.example", "x/y")
            answers = {target: state for target, state in zip(targets, states) if state}
            with unittest.mock.patch.object(status, "_site_twice", lambda target: dict(answers[target])), \
                    unittest.mock.patch.object(status, "repository", lambda target: dict(answers[target])):
                now = status.check([[target, target, target] for target in answers])
            self.assertEqual([one["state"] for one in now.values()], expected)
        # The one that was heard looks the same as the silent ones in every other way, but it is not one of them.
        with unittest.mock.patch.object(status, "_site_twice", lambda target: dict(down)):
            now = status.check([[t, t, t] for t in ("https://a.example", "https://b.example", "http://localhost:1")])
        self.assertEqual([one["state"] for one in now.values()], ["offline", "offline", "bad"])
        # Two websites on one server that says no: that is a failure. Without any answer it is one after a while.
        rows, told = [["1", "https://a.example", "A"], ["2", "https://b.example", "B"]], []
        answer = fine

        def look():
            with unittest.mock.patch.object(status, "_site_twice", lambda target: dict(answer)):
                now = status.check(rows, lambda *a: told.append(a))
            sensors.write(sensors.CACHE / "status.json", json.dumps({"value": now}))
            return [one["state"] for one in now.values()]
        look()
        answer = {**down, "heard": True}
        self.assertEqual((look(), told), (["bad"] * 2, [("A", False), ("B", False)]))
        answer = fine
        look()
        told.clear()
        answer = down
        self.assertEqual([look()[0] for _ in range(4)], ["offline", "offline", "bad", "bad"])
        self.assertEqual(told, [("A", False), ("B", False)])
        self.assertTrue(status.site("http://127.0.0.1:1/")["heard"])
        self.assertTrue(status.site(self.server([None]))["heard"])

    def test_a_file_written_by_hand(self):
        sensors.write(status.FILE, "https://[x\nhttps:///x\tA\n\na.example\n x/y \tMine\nhttps://github.com/c/d\nhttps://a.example\tTwice\nx/y\n")
        self.assertEqual([row[1:] for row in status.entries()], [["https://a.example", "a.example"], ["x/y", "Mine"], ["c/d", "c/d"]])

    def test_status_on_screen(self):
        self.addCleanup(setattr, status, "PAUSE", status.PAUSE)
        status.PAUSE = 0.05
        address = self.server([200])
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            self.assertEqual(g.status_command([]), 0)
            self.assertEqual(g.status_command(["add", address + "?token=secret", "Shop"]), 0)
            self.assertEqual(g.status_command(["list"]), 0)
            self.assertEqual(g.status_command(["add", "http://127.0.0.1:1/"]), 1)
            self.assertEqual(g.status_command(["add", "nonsense"]), 2)
            # Somebody else is just asking: the answer still has to be the true one.
            (sensors.CACHE / "status.lock").touch()
            self.assertEqual(g.status_command([]), 1)
            (sensors.CACHE / "status.lock").unlink()
            self.assertEqual(g.status_command(["remove", "7"]), 2)
        self.assertNotIn("secret", out.getvalue() + "".join(file.read_text() for file in sensors.CACHE.glob("*")))
        self.assertEqual(status.FILE.stat().st_mode & 0o777, 0o600)
        data = g.Data()
        data.value["status"] = sensors.refresh("status")
        self.assertEqual(g.short("status", data)[2], "1 down")
        for w in (20, 36, 60):
            card = [plain(row) for row in g.card_status(data, w)]
            self.assertTrue(card[0].startswith("● 127.0.0"), card)
            self.assertTrue(all(g.width(row) <= w for row in card))
        with contextlib.redirect_stdout(out):
            g.status_command(["remove", "1"])
            g.status_command(["remove", "1"])
        self.assertFalse(status.FILE.exists())

    # ── Gadgets of the user ──────────────────────────────────────────
    def program(self, name, text, rights=0o700):
        own.FOLDER.mkdir(mode=0o700, parents=True, exist_ok=True)
        file = own.FOLDER / name
        file.write_text("#!/bin/sh\n" + text)
        file.chmod(rights)
        self.addCleanup(file.unlink, missing_ok=True)
        return file

    def test_only_safe_programs_are_run(self):
        self.program("good.sh", "# noctra-title: Fine\x1b[31m\n# noctra-every: 5m\n# noctra-bar: on\n")
        self.program("open", "", 0o722)
        self.program("text", "", 0o600)
        self.program("cpu", "")
        self.program("Big", "")
        found = own.found(set(sensors.GADGETS))
        self.assertEqual(list(found), ["good"])
        self.assertEqual((found["good"]["title"], found["good"]["every"], found["good"]["bar"], found["good"]["greeting"]), ("Fine[31m", 300, True, False))
        own.FOLDER.chmod(0o777)
        self.assertEqual(own.found(set()), {})
        own.FOLDER.chmod(0o700)

    def test_nobody_else_can_put_a_program_there(self):
        folder = Path(HOME.name) / "elsewhere"
        folder.mkdir()
        target = folder / "x"
        target.write_text("#!/bin/sh\necho hi\n")
        target.chmod(0o755)
        link = self.program("linked", "")
        link.unlink()
        link.symlink_to(target)
        self.assertEqual(own.safe(link), os.path.realpath(target))
        self.assertEqual(own.value(link)["lines"], ["hi"])
        for place in (folder, target, sensors.CONFIG):
            before = place.stat().st_mode & 0o7777
            place.chmod(0o777)
            self.assertIsNone(own.safe(link), place)
            self.assertIsNone(own.value(link))
            place.chmod(before)
        # A link to a folder, that lies where others may put another one.
        (folder / "way").symlink_to(target.parent)
        link.unlink()
        link.symlink_to(folder / "way" / "x")
        self.assertEqual(own.safe(link), os.path.realpath(target))
        aside = Path(HOME.name) / "aside"
        aside.mkdir()
        (aside / "way").symlink_to(folder)
        link.unlink()
        link.symlink_to(aside / "way" / "x")
        self.assertIsNotNone(own.safe(link))
        aside.chmod(0o777)
        self.assertIsNone(own.safe(link))
        aside.chmod(0o700)
        real = os.lstat
        with unittest.mock.patch.object(own.os, "lstat", lambda place: unittest.mock.Mock(st_uid=os.getuid() + 1, st_mode=real(place).st_mode)):
            self.assertIsNone(own.safe(link))
        link.unlink()
        link.symlink_to(link)
        self.assertIsNone(own.safe(link))
        link.unlink()
        link.symlink_to(target)
        with unittest.mock.patch.object(own, "_private_group", lambda number: False):
            target.chmod(0o775)
            self.assertIsNone(own.safe(link))
        with unittest.mock.patch.object(own, "_private_group", lambda number: True):
            self.assertIsNotNone(own.safe(link))
        with unittest.mock.patch.object(own, "_owners", lambda: {os.getuid() + 1}):
            self.assertIsNone(own.safe(link))
        # Data beside the program does not hide it.
        link.with_name("linked.json").write_text("{}")
        self.assertEqual(own.path("linked"), link)
        link.with_name("linked.json").unlink()

    def test_programs_that_misbehave(self):
        begin = time.monotonic()
        self.assertEqual(own.value(self.program("a", "sleep 30 & echo hi")), {"ok": True, "lines": ["hi"]})
        self.assertLess(time.monotonic() - begin, 3)
        self.assertEqual(own.value(self.program("b", "echo x; exit 3")), {"ok": False, "lines": []})
        code, text, _ = own.ask(self.program("c", "yes"), 0.7)
        self.assertEqual((code, len(text)), (None, own.LETTERS))
        self.assertEqual(own.ask(self.program("d", "(sleep 20; echo late) & wait"), 0.5)[0], None)
        self.assertEqual(own.ask(self.program("e", "exec >&- 2>&-; sleep 0.3"), 5)[0], 0)
        self.assertLess(time.monotonic() - begin, 6)
        self.assertEqual(own.tidy("\x1b[31mred\x1b[0m\x1b]0;title\x07\tright\tmore\r\n\x1bPbad\n\n"), ["red\tright more", "Pbad"])
        broken = own.FOLDER / "f"
        broken.write_text("#!/nowhere/program\n")
        broken.chmod(0o700)
        self.assertEqual(own.ask(broken)[0], 126)
        broken.unlink()

    def test_a_gadget_of_the_user_is_like_all_the_others(self):
        self.program("tea", "# noctra-title: Tea # 1\n# noctra-bar: on\nprintf ':green 5 cups # 1\\tnow\\n:bar 70\\n:graph 1 -2 nan inf 1e999 x\\n:bar\\n'")
        kept = [dict(part) for part in (sensors.GADGETS, sensors.SLOW, sensors.KEYS, g.Data.EVERY, g.CARDS, g.SIGN, g.OWN)], g.BAR, g.WELCOME
        try:
            g.adopt()
            data = g.Data()
            self.assertIn("tea", data.on)
            data.once(["tea"], True)
            self.assertEqual(g.short("tea", data)[2:], ["5 cups # 1 now", "green"])
            self.assertIn("5 cups ## 1 now", "".join(g.line(g.BAR, data, 200, g.short, g.tmux_paint)))
            for w in (10, 36):
                card = g.CARDS["tea"](data, w)
                self.assertEqual(len(card), 5)
                self.assertTrue(all(g.width(row) <= w for row in card), card)
            self.assertIn("Tea # 1", plain(g.frame("tea", card, 40)[0]))
            self.assertEqual(plain(g.own_line(":graph 4 4 0", 9)[0]), "⣿" * 6 + "⠀" * 3)
            sensors.switch(["tea"], False)
            self.assertNotIn("tea", sensors.enabled())
            gone = sensors.GADGETS.pop("tea")
            sensors.switch(["cpu"], False)
            sensors.GADGETS["tea"] = gone
            self.assertNotIn("tea", sensors.enabled())
            (own.FOLDER / "tea").chmod(0o600)
            data.value["tea"] = None
            self.assertIsNone(g.CARDS["tea"](data, 40))
            (own.FOLDER / "tea").chmod(0o700)
            data.value["tea"] = {"ok": False, "lines": []}
            self.assertIn("noctra gadgets test tea", " ".join(map(plain, g.CARDS["tea"](data, 40))))
            self.assertIsNone(g.short("tea", data))
        finally:
            for part, before in zip((sensors.GADGETS, sensors.SLOW, sensors.KEYS, g.Data.EVERY, g.CARDS, g.SIGN, g.OWN), kept[0]):
                part.clear()
                part.update(before)
            g.BAR, g.WELCOME = kept[1:]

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

    def test_the_cat_does_not_jump(self):
        """Whatever changes, it only takes small steps and never leaves out a pose."""
        seen = set()
        for seed in range(6):
            chance, width = random.Random(seed), 90
            cat = scene.Cat("walk", width, seed)
            t, mood, before = 100.0, "walk", None
            for _ in range(6000):
                t += chance.choice((0.05, 0.12, 0.25))
                if chance.random() < 0.02:
                    mood = chance.choice(("walk", "run", "sit", "sleep", "work", "happy", "dance", "tired"))
                cat.step(t, mood, width)
                now = (cat.pose, cat.place, cat.right)
                if before:
                    self.assertLessEqual(abs(now[1] - before[1]), scene.Cat.RUN * 0.25 + 0.1)
                    if before[2] != now[2]:
                        self.assertIn(before[0], ("turn", "stand"))
                    if now[0] == "sit" and before[0] != "sit":
                        self.assertIn(before[0], ("profile", "doze", "half"))
                self.assertTrue(12 <= cat.place <= width - 12, cat.place)
                seen.add(now[0])
                before = now
        self.assertEqual(seen, set(scene.POSES))
        # With the computer it looks at the screen, and there is room for it.
        for i in range(400):
            cat.step(t + i * 0.1, "work", width)
        self.assertEqual((cat.pose, cat.right, cat.place <= width - 23), ("sit", False, True))
        # It sits down where it is, not at one certain place.
        places = []
        for seed in range(30):
            cat = scene.Cat("run", width, seed)
            cat.step(0, "run", width)
            for i in range(1, 60 + seed * 5):
                cat.step(i * 0.1, "run", width)
            for mood in ("sit", "work", "sleep", "dance"):
                before = i * 0.1
                start = None
                for i in range(i + 1, i + 90):
                    cat.step(i * 0.1, mood, width)
                    start = cat.place if cat.mood == mood and start is None else start
                self.assertLess(i * 0.1 - before, 10)
                if mood != "work":
                    # The way it needs to slow down, not more.
                    self.assertLess(abs(cat.place - start), 7)
            places.append(round(cat.place))
        self.assertGreater(max(places) - min(places), width / 3)
        for narrow in range(25, 40):
            cat = scene.Cat("walk", narrow, narrow)
            for i in range(300):
                cat.step(i * 0.1, "walk" if i < 90 else "work", narrow)
            self.assertEqual((cat.pose, cat.right), ("sit", False), narrow)
        # A load that goes up and down does not make it nervous.
        cat = scene.Cat("sit", width, 1)
        for i in range(200):
            cat.step(i * 0.1, "run" if i // 10 % 2 else "sit", width)
        self.assertEqual((cat.mood, cat.pose), ("sit", "sit"))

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
