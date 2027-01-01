"""`noctra speed` against a small server on this computer: python3 tests/test_speed.py"""
import contextlib
import http.server
import io
import json
import os
import re
import stat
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
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "gadgets"))
import noctra_gadgets as g  # noqa: E402
import speed  # noqa: E402


class Server(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    code, received, rate, stuck, upload, quiet, timing = 200, 0, 0, 0, 200, False, "cfSpeedEdge;dur=0.01, cfSpeedWorker;dur=0.02"
    lock, free = threading.Lock(), 0.0

    def slow(self, size):
        """All connections together get `rate` bytes per second."""
        if self.rate:
            with self.lock:
                start = type(self).free = max(type(self).free, time.monotonic()) + size / self.rate
            time.sleep(max(start - time.monotonic(), 0))

    def answer(self, size):
        self.send_response(self.code)
        self.send_header("Content-Length", str(size))
        self.send_header("CF-RAY", "abc123-FRA")
        if self.code == 429:
            self.send_header("Retry-After", "3538")
        self.send_header("Server-Timing", self.timing)
        self.end_headers()

    def do_GET(self):
        size = int(self.path.rpartition("=")[2]) if self.code == 200 else 0
        if not size and self.quiet and self.free:
            time.sleep(3)
        self.answer(size)
        with self.lock:
            stuck, type(self).stuck = self.stuck if size else 0, 0 if size else self.stuck
        piece = 4096 if self.rate else 65536
        while size > 0:
            self.slow(piece)
            self.wfile.write(b"x" * min(size, piece))
            size -= piece
            if stuck:
                time.sleep(stuck)
                stuck = 0

    def do_POST(self):
        left = int(self.headers["Content-Length"])
        if self.upload != 200:
            self.code, self.close_connection = self.upload, True
            return self.answer(0)
        while left > 0:
            piece = self.rfile.read(min(left, 4096 if self.rate else 65536))
            self.slow(len(piece))
            if not piece:
                return
            left -= len(piece)
            type(self).received += len(piece)
        self.answer(0)

    def log_message(self, *_):
        pass


class Quiet(http.server.ThreadingHTTPServer):
    daemon_threads = True

    def handle_error(self, *_):
        pass  # The test ends in the middle of a transfer, and that is right.


class Speed(unittest.TestCase):
    def setUp(self):
        self.server = Quiet(("127.0.0.1", 0), Server)
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)
        Server.code, Server.received, Server.rate, Server.stuck, Server.upload, Server.quiet, Server.free = 200, 0, 0, 0, 200, False, 0.0
        Server.timing = "cfSpeedEdge;dur=0.01, cfSpeedWorker;dur=0.02"
        speed.ROAD.clear()
        speed.FILE.unlink(missing_ok=True)
        for name, value in (("SERVER", f"http://127.0.0.1:{self.server.server_port}"), ("SECONDS", 0.8), ("WARM", 0.2)):
            change = unittest.mock.patch.object(speed, name, value)
            change.start()
            self.addCleanup(change.stop)

    def run_it(self, *arguments):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = speed.command(list(arguments))
        return code, out.getvalue(), err.getvalue()

    def test_a_whole_test(self):
        code, out, _ = self.run_it("--json")
        result = json.loads(out)
        self.assertEqual((code, result["place"]), (0, "FRA"))
        self.assertTrue(result["down"] > 1e6 and result["up"] > 1e6 and result["ping"] > 0)
        self.assertGreater(Server.received, 65536)
        self.assertIn(result["grade"], speed.COLORS)
        self.assertEqual(json.loads(speed.FILE.read_text()), [result])
        self.assertEqual(stat.S_IMODE(speed.FILE.stat().st_mode), 0o600)
        self.assertIn("Download:", self.run_it()[1])
        self.assertIn("median", self.run_it("history")[1])
        self.assertEqual(len(json.loads(self.run_it("history", "--json")[1])), 2)
        self.run_it("history", "clear")
        self.assertIn("No result yet", self.run_it("history")[1])
        self.assertEqual(self.run_it("what")[0], 2)

    def test_refused_and_without_network(self):
        Server.code = 429
        code, _, err = self.run_it()
        self.assertEqual(code, 1)
        self.assertIn("429", err)
        self.assertIn("about 59 minutes", err)
        with unittest.mock.patch.object(speed, "SERVER", "http://127.0.0.1:1"):
            code, _, err = self.run_it()
        self.assertEqual(code, 1)
        self.assertIn("No connection", err)
        self.assertEqual(speed.results(), [])

    def test_slow_lines_are_measured_too(self):
        Server.rate = 250_000  # 2 Mbit/s
        with unittest.mock.patch.object(speed, "SECONDS", 4), unittest.mock.patch.object(speed, "WARM", 1):
            test = speed.Test()
            test.transfer("down")
            # A large buffer of the server would take the data long before they are counted.
            self.server.socket.setsockopt(speed.socket.SOL_SOCKET, speed.socket.SO_RCVBUF, 8192)
            test.transfer("up")
        for name in ("down", "up"):
            self.assertTrue(1.4e6 < test.result[name] < 2.6e6, test.result)

    def test_a_refused_upload_is_no_result(self):
        Server.upload = 429
        code, out, err = self.run_it("--json")
        self.assertEqual((code, out), (1, ""))
        self.assertIn("429", err)
        self.assertEqual(speed.results(), [])

    def test_a_stuck_download_does_not_count_as_upload(self):
        Server.stuck = 3
        test = speed.Test()
        test.transfer("down")
        start = time.monotonic()
        seen = []
        receive = speed.Work.count
        with unittest.mock.patch.object(speed.Work, "count", lambda work, size: (seen.append(work.name), receive(work, size))):
            test.transfer("up")
        self.assertEqual(set(seen), {"up"})
        self.assertLess(time.monotonic() - start, 3)

    def test_no_answer_under_load_is_the_worst(self):
        Server.rate, Server.quiet = 2_000_000, True
        with unittest.mock.patch.object(speed, "SECONDS", 3.3):
            test = speed.Test()
            test.result["ping"] = 1
            test.transfer("down")
        self.assertEqual((test.result["down_ping"], test.silent), (None, True))
        good = dict(speed.fits({**test.result, "down": 1e9, "up": 1e9, "up_ping": 5}))
        self.assertEqual((good["web"], good["call"], good["game"]), (True, False, False))

    def test_refused_questions_are_no_bad_grade(self):
        ping = speed.Line.ping

        def refuse(line):
            if threading.current_thread() is threading.main_thread():
                return ping(line)
            raise speed.Failed("429")
        with unittest.mock.patch.object(speed.Line, "ping", refuse):
            result = speed.Test().run()
        self.assertEqual((result["down_ping"], result["grade"]), (None, ""))
        self.assertEqual([name for name, _ in speed.fits(result)], ["web", "video"])

    def test_a_line_that_was_cut_stays_closed(self):
        line = speed.Line(speed.SERVER)
        line.ping()
        line.cut()
        for _ in range(2):
            with self.assertRaises((OSError, speed.http.client.HTTPException)):
                line.ping()
        line.close()

    def test_strange_answers_and_no_place_to_keep(self):
        Server.timing = "cfSpeedEdge;dur=1.2.3, cfSpeedWorker;dur=" + "9" * 400
        self.assertEqual(self.run_it("--json")[0], 0)
        with unittest.mock.patch.object(speed.sensors, "write", side_effect=OSError("full")):
            code, out, err = self.run_it("--json")
        self.assertEqual((code, json.loads(out)["place"]), (1, "FRA"))
        self.assertIn("full", err)

    def test_an_address_that_does_not_answer(self):
        port = self.server.server_port
        family = speed.socket.AF_INET, speed.socket.SOCK_STREAM, 6, ""
        with unittest.mock.patch.object(speed.socket, "getaddrinfo", lambda *a, **k: [(*family, ("127.0.0.1", 1)), (*family, ("127.0.0.1", port))]) as _:
            line = speed.Line(f"http://localhost:{port}")
            self.assertGreater(line.ping()[0], 0)
            line.close()
        self.assertEqual(speed.ROAD["localhost", port][0][4], ("127.0.0.1", port))

    def test_a_limit_of_data(self):
        with unittest.mock.patch.object(speed, "MOST", 1_000_000), unittest.mock.patch.object(speed, "SECONDS", 20):
            test = speed.Test()
            test.transfer("down")
        self.assertGreater(test.result["down"], 0)

    def test_grades_and_numbers(self):
        self.assertEqual([speed.grade(one) for one in (-3, 4, 29, 59, 199, 399, 400, None)], ["A+", "A+", "A", "B", "C", "D", "F", ""])
        self.assertEqual([speed.speed(one) for one in (1.234e6, 48.84e6, 530.6e6, 999.7e6, 2.5e9)],
                         [("1.23", "Mbit/s"), ("48.8", "Mbit/s"), ("531", "Mbit/s"), ("1.00", "Gbit/s"), ("2.50", "Gbit/s")])
        good = dict(speed.fits({"down": 5e8, "up": 5e7, "ping": 19, "down_ping": 40, "up_ping": 30}))
        slow = dict(speed.fits({"down": 2e7, "up": 1e6, "ping": 80, "down_ping": 900, "up_ping": 900}))
        self.assertEqual((all(good.values()), [name for name, fine in slow.items() if fine]), (True, ["web"]))

    def test_the_picture_fits(self):
        test = speed.Test()
        states = [lambda: None, lambda: test.pings["idle"].append(12.3), lambda: (setattr(test, "part", "down"), test.speeds["down"].extend([1e9] * 30)),
                  lambda: test.result.update(ping=12.0, jitter=1.0, place="FRA", down=10**9, up=10**7, down_ping=90.0, up_ping=20.0, grade="C")]
        for change in states:
            change()
            for w in (2, 6, 20, 40, 56, 80, 200):
                for line in speed.card(test, w):
                    self.assertLess(g.width(line), w, (w, line))
        text = re.sub(r"\x1b\[[0-9;]*m", "", "\n".join(speed.card(test, 80)))
        self.assertIn("calls can stutter", text)

    def test_strange_results(self):
        speed.FILE.parent.mkdir(parents=True, exist_ok=True)
        speed.FILE.write_text('[1, {"time": "x"}, {"time": 1e30, "down": 1, "up": 1, "ping": 1}, {"time": 1, "down": 1, "up": 1, "ping": 1, "grade": []}, {"time": 1, "down": 1e8, "up": 1e7, "ping": 5, "grade": "\\u001b[2J"}]')
        out = self.run_it("history")[1]
        self.assertNotIn("\x1b[2J", out)
        self.assertEqual(len(speed.results()), 1)


if __name__ == "__main__":
    unittest.main()
