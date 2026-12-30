"""The small landscape of the dashboard: a cat that lives with the computer, below a sky with the real weather.

Everything is a function of the time: no state, so any size and any speed gives the same picture. Two pixels share one
character: the upper half is its colour, the lower half its background.

The fine picture has twice as many points in both directions. One character then holds two by four of them, but still only two
colours. The characters for that (octants, Unicode 16) are known to some terminals only. For the others two points share one row.
"""
import collections
import functools
import math
import random


@functools.lru_cache(256)
def rgb(color):
    return tuple(int(color[i:i + 2], 16) for i in (1, 3, 5))


def mix(a, b, share):
    share = min(max(share, 0.0), 1.0)
    return tuple(round(x + (y - x) * share) for x, y in zip(a, b))


def _distance(a, b):
    return (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2 + (a[2] - b[2]) ** 2


def _chance(*seed):
    """A number between 0 and 1 that is always the same for the same seed."""
    value = 2166136261
    for part in seed:
        value = ((value ^ (int(part) & 0xffffffff)) * 16777619) & 0xffffffff
        value ^= value >> 13
    return (value * 2654435761 & 0xffffffff) / 2 ** 32


# Every character for two by four points: bit 0 is the upper left point, bit 1 the one beside it, bit 7 the lower right one.
# Unicode has 230 of them in this order. The other ones existed before.
_KNOWN = {
    0: 0x20, 1: 0x1cea8, 2: 0x1ceab, 3: 0x1fb82, 5: 0x2598, 10: 0x259d, 15: 0x2580, 20: 0x1fbe6, 40: 0x1fbe7, 63: 0x1fb85,
    64: 0x1cea3, 80: 0x2596, 85: 0x258c, 90: 0x259e, 95: 0x259b, 128: 0x1cea0, 160: 0x2597, 165: 0x259a, 170: 0x2590, 175:
    0x259c, 192: 0x2582, 240: 0x2584, 245: 0x2599, 250: 0x259f, 252: 0x2586, 255: 0x2588,}
_new = iter(range(0x1CD00, 0x1CDE6))
OCTANTS = [chr(_KNOWN[i] if i in _KNOWN else next(_new)) for i in range(256)]
QUADRANTS = " ▘▝▀▖▌▞▛▗▚▐▜▄▙▟█"


def smooth(rows):
    """Twice the size with round corners instead of stairs (the method is known as Scale2x)."""
    wide = max(map(len, rows))
    rows = [row.ljust(wide, ".") for row in rows]
    result = []
    for y, row in enumerate(rows):
        first, second = "", ""
        for x, mark in enumerate(row):
            up, down = rows[max(y - 1, 0)][x], rows[min(y + 1, len(rows) - 1)][x]
            left, right = row[max(x - 1, 0)], row[min(x + 1, wide - 1)]
            corners = [mark] * 4
            # Only the outline gets rounder. Eyes, nose and stripes would melt.
            if up != down and left != right and mark in "#Tw.":
                corners = [side if side == other and side in "#Tw." else mark
                           for side, other in ((left, up), (right, up), (left, down), (right, down))]
            first += corners[0] + corners[1]
            second += corners[2] + corners[3]
        result += [first, second]
    return result


def face_details(rows):
    """Room for what the simple picture cannot show: large eyes with a light in them, a small nose and whiskers.

    One character has two colours only. So every eye and each half of the nose fills exactly one character.
    """
    rows = [list(row) for row in rows]

    def put(y, x, marks):
        for i, mark in enumerate(marks):
            if 0 <= y < len(rows) and 0 <= x + i < len(rows[y]):
                rows[y][x + i] = mark
    for y in range(0, len(rows), 2):
        line = "".join(rows[y])
        for x in range(0, len(line) - 1, 2):
            if line[x:x + 2] == "oo":
                put(y - 2, x, "*o")
                put(y - 1, x, "oo")
        if "pppp" in line and y > 8 and len(line) < 40:
            x = line.index("pppp")
            put(y, x, "wppw")
            put(y + 1, x, "wwww")
            for place in (x - 8, x + 10):
                put(y - 1, place, "hh")
                put(y + 1, place, "hh")
    return ["".join(row) for row in rows]


# ── The cat ──────────────────────────────────────────────────────────
# "#" fur, "s" stripe, "w" light fur, "o" eye, "p" nose and ears, "c" collar or scarf
SIT = """
.#......#........
.##....##........
.#p####p#........
.########........
.#o#ss#o#........
.###pp###........
..#wwww#.........
...cccc..........
..#######........
..#ww#####.....T.
..#ww##s###....T.
..#ww##s###...TT.
..#ww#######.TT..
..#w##w######T...
"""
SIDE = """
...............#..#.
T..............#p##.
T.............######
TT............###o##
.TT...........#####p
..T##s##s##s##cwww..
...###s##s##s#c#....
...############.....
...###########......
"""
LEGS = ("""
...##.##...##.##....
...#...#...#...#....
""", """
....###.....###.....
....#.#.....#.#.....
""", """
..##...##.##...##...
.##.....###.....##..
""", """
.....##.....##......
.....#.#....#.#.....
""")
SLEEP = """
...#..#..............
...#p##..######......
..######s##s##s##....
..#-##-############..
..##pp##ww##########.
...####wwww#########.
....TTTTTTTTTTTTT##..
"""

# Between standing and sitting, then sitting seen from the side.
HALF = """
...............#..#.
...............#p##.
..............######
T.............###o##
TT.............#####p
.TT.......####cwww..
..T..####s##s#c#....
...##s##s######.....
..############......
..####...###.##.....
..###....##..##.....
"""
PROFILE = """
...............#..#.
...............#p##.
..............######
..............###o##
..............######p
............###cww..
...........##s#c#...
..........##s####...
.........##s#####...
.........####.###...
T.......#####.###...
TTTTTTT######.####..
"""
# After sleeping.
STRETCH = """
..T.................
.TT.................
.T..................
.T.####.............
..##s##s#....#..#...
..###s##s##..#p##...
..#########s######..
..###...######-###..
..##......#####cwwp.
..##........#######.
"""
# While it turns round.
FRONT = """
.#......#.
.##....##.
.#p####p#.
.########.
.#o#ss#o#.
.###pp###.
..#wwww#..
...cccc...
..#ww###..
..#ww###..
..######..
..##..##..
..##..##..
"""

FACES = {"sleep": "=-.-=", "run": "=>.<=", "dance": "=^o^=", "happy": "=^o^=", "tired": "=;.;=", "work": "=o.o="}


def face(mood):
    return FACES.get(mood, "=^.^=")


def mood(cpu, hour, battery=None, playing=False, focus=False, happy=False, moment=0.0):
    """What the cat does. The first reason that fits wins."""
    if happy:
        return "happy"
    if focus:
        return "work"
    if battery and battery[1] == "left" and battery[0] <= 15:
        return "tired"
    if (cpu or 0) >= 0.5:
        return "run"
    if playing:
        return "dance"
    if hour >= 23 or hour < 6:
        return "sleep"
    if (cpu or 0) >= 0.2:
        return "walk"
    # Nothing to do: every half minute something else.
    return ("sit", "walk", "sit", "sleep", "sit")[int(_chance(moment // 30, 7) * 5)]


def _rows(*parts):
    return [row for part in parts for row in part.strip("\n").split("\n")]


# Pose: picture, column of the body that stays in place, column of the head, seconds it lasts at least.
POSES = {"move": (SIDE, 10, 16, 0.2), "stand": (SIDE, 10, 16, 0.25), "half": (HALF, 10, 16, 0.16), "profile": (PROFILE, 12, 16, 0.45),
         "sit": (SIT, 6, 4, 1.0), "doze": (SLEEP, 7, 5, 0.9), "sleep": (SLEEP, 7, 5, 1.5), "stretch": (STRETCH, 9, 15, 1.1), "turn": (FRONT, 5, 4, 0.22)}
# The next pose on the way from one to another. Nothing is skipped, so nothing jumps.
WAYS = {"move": {"sleep": "doze", "doze": "stretch", "stretch": "stand", "sit": "profile", "profile": "half", "half": "stand", "stand": "move"},
        "stand": {"sleep": "doze", "doze": "stretch", "stretch": "stand", "sit": "profile", "profile": "half", "half": "stand"},
        "sit": {"sleep": "doze", "doze": "sit", "stretch": "stand", "stand": "half", "half": "profile", "profile": "sit"},
        "sleep": {"doze": "sleep", "stretch": "stand", "stand": "half", "half": "profile", "profile": "sit", "sit": "doze"}}


class Cat:
    """Where the cat is and what it does. It follows a new mood step by step: it slows down, stands, sits down and only then falls asleep."""
    WALK, RUN, BRAKE, SPEED_UP = 6.0, 14.0, 16.0, 11.0

    def __init__(self, mood="sit", width=80, seed=None):
        self.mood, self.wish, self.since = mood, mood, 0.0
        self.random, self.t = random.Random(seed), None
        self.width = width
        self.place, self.right, self.speed, self.way = self.home(), False, 0.0, 0.0
        self.pose = {"walk": "move", "run": "move", "sleep": "sleep", "tired": "sleep"}.get(mood, "sit")
        self.lasted, self.goal, self.rest, self.sits = 9.0, None, 0.0, False

    def home(self):
        """Where a picture without a before shows it: in the left third, with room for the computer."""
        low, high = self.edges()
        return float(min(max((self.width - 17) // 3 + 6, low), high))

    def edges(self):
        return 12.0, max(self.width - 13.0, 12.0)

    def step(self, t, mood, width):
        """The picture at this time. t runs evenly, however often somebody looks."""
        past, self.t = 0.0 if self.t is None else min(max(t - self.t, 0.0), 0.5), t
        if width != self.width:
            self.width = width
            self.place = min(max(self.place, self.edges()[0]), self.edges()[1])
            self.goal = None
        # The load jumps up and down every second. Only what stays for a moment changes the mood.
        self.since = 0.0 if mood != self.wish else self.since + past
        self.wish = mood
        if mood != self.mood and (self.since >= 2.5 or "happy" in (mood, self.mood) or mood == "work"):
            self.mood, self.goal, self.rest = mood, None, 0.0
        # In small steps, so that a slow terminal shows the same way as a fast one.
        while past > 0:
            self._tick(min(past, 0.04))
            past -= 0.04

    def _target(self, past):
        """The pose it is on the way to."""
        if self.mood in ("sleep", "tired"):
            return "sleep"
        if self.mood == "happy":
            return "sit" if self.pose in ("sit", "sleep", "doze", "profile") else "stand"
        if self.mood in ("walk", "run"):
            if self.rest > 0:
                self.rest -= past
                return "sit" if self.sits else "stand"
            low, high = self.edges()
            if self.goal is None:
                if self.mood == "run":
                    self.goal = high if self.place < (low + high) / 2 else low
                else:
                    self.goal = self.random.uniform(low, high)
                    if abs(self.goal - self.place) < 12:
                        self.goal = high if self.place < (low + high) / 2 else low
            return "move" if abs(self.goal - self.place) > 1 else "stand"
        # It sits down wherever it is. Only the computer needs some room beside it.
        if self.mood == "work" and self.goal is None and self.place > max(self.width - 24.0, self.edges()[0]) + 1:
            self.goal = max(self.width - 26.0, self.edges()[0])
        if self.goal is not None:
            return "move"
        # The computer stands on its left.
        return "stand" if self.mood == "work" and self.right else "sit"

    def _tick(self, past):
        self.lasted += past
        target = self._target(past)
        if self.pose == "move":
            left = (self.goal - self.place) * (1 if self.right else -1) if self.goal is not None else 0.0
            wanted = self.RUN if self.mood == "run" else self.WALK
            if target != "move" or left <= self.speed ** 2 / (2 * self.BRAKE) + 0.3:
                wanted = 0.0 if target != "move" or left <= 0.5 else 2.0
            change = (self.BRAKE if wanted < self.speed else self.SPEED_UP) * past
            self.speed = max(wanted, self.speed - change) if wanted < self.speed else min(wanted, self.speed + change)
            self.place += self.speed * past * (1 if self.right else -1)
            self.way += self.speed * past
            low, high = self.edges()
            if not low <= self.place <= high:
                self.place, self.speed = min(max(self.place, low), high), 0.0
            if self.speed == 0.0:
                self._arrive()
            return
        if self.lasted < POSES[self.pose][3]:
            return
        if self.pose == "turn":
            self.right = not self.right
            self._to("stand")
        elif self.pose == "stand" and (target == "move" and (self.goal > self.place) != self.right or self.mood == "work" and target == "stand"):
            self._to("turn")
        elif target != self.pose:
            self._to(WAYS[target][self.pose])

    def _arrive(self):
        if self.goal is not None and self.mood == "walk":
            # A look around, or a little rest.
            self.sits = self.random.random() < 0.5
            self.rest = self.random.uniform(5, 11) if self.sits else self.random.uniform(0.8, 2.5)
        self.goal = None
        self._to("stand")

    def _to(self, pose):
        self.pose, self.lasted = pose, 0.0

    def picture(self, t):
        """Rows, mirrored?, column of the left edge, how far it jumps, column of the head."""
        pose, name = self.pose, self.mood
        image, middle, head, _ = POSES[pose]
        rows, hop = _rows(image), 0
        if pose in ("move", "stand"):
            # The legs follow the way, so the paws do not slide.
            step = int(self.way / 1.5) % 4 if pose == "move" else 0
            rows += _rows(LEGS[step])
            hop = 1 if pose == "move" and self.speed > 9 and step in (1, 3) else 0
        if pose == "doze":
            rows[3] = rows[3].replace("-", "o")
        elif pose == "sleep" and t % 3 >= 1.8:
            rows = [rows[1].replace("p", "#"), *rows[1:]]  # Breathing.
        elif pose == "sit":
            if int(t * 1.6) % 2:
                rows[9:14] = [row.replace("T", ".") for row in rows[9:12]] + [rows[12][:-4] + "TTT.", rows[13]]
            if name == "dance" and int(t * 2.4) % 2:
                rows = [row[8::-1].ljust(9, ".") + row[9:] if i < 7 else row for i, row in enumerate(rows)]
            if name == "dance":
                hop = round(abs(math.sin(t * 7.5)) * 1.4)
        if t % 4 < 0.18 and pose not in ("sleep", "stretch") and name != "happy":
            rows = [row.replace("o", "-") for row in rows]
        if name == "happy" and pose in ("sit", "stand"):
            hop = round(abs(math.sin(t * 7.5)) * 3)
        width = max(map(len, rows))
        # From the front the tail is on the side where it was before.
        mirror = not self.right if pose in ("move", "stand", "half", "profile", "stretch") else self.right
        if mirror:
            middle, head = width - 1 - middle, width - 1 - head
        left = math.floor(self.place) - middle
        return rows, mirror, left, hop, left + head


# ── The picture ──────────────────────────────────────────────────────
class Scene:
    """width in characters, height in lines"""

    def __init__(self, palette, width, height, light=False, fine=""):
        self.color = {name: rgb(value) for name, value in palette.items() if len(value) == 7}
        self.w, self.h, self.light = width, height * 2, light
        # Everything below is placed in the coordinates of the simple picture. "n" points of the picture are one step of them.
        self.fine, self.n = fine, 2 if fine else 1
        self.text = {}

    def draw(self, t, sky=None, cat=None, cpu=0.0, hour=12.0, season="winter"):
        """sky: clear, clouds, fog, rain, snow, storm or season; cat: a Cat or what mood() says. None leaves it out."""
        self.text = {}
        night = hour < 6.5 or hour >= 20
        ground = self.h - 2
        self._background(night, hour, sky)
        if sky:
            self._sky(t, sky, night, season)
        self._ground(ground, season, sky)
        if sky:
            self._falling(t, sky, season, ground, night)
        if cat:
            self._place_cat(t, cat, sky if sky != "season" else None, ground)
        return self.lines()

    def _background(self, night, hour, sky):
        c = self.color
        if sky is None:
            self.pixels = [[c["bg"]] * (self.w * self.n) for _ in range(self.h * self.n)]
            return
        share = 0.05 if night else 0.2 if sky in ("rain", "storm", "fog", "snow", "clouds") else 0.32
        top = mix(c["bg"], c["blue"], share)
        # Dawn and dusk are warm at the horizon.
        warm = max(0.0, 1 - abs(hour - 7) / 1.6, 1 - abs(hour - 19) / 1.8)
        low = mix(mix(c["bg"], c["cyan"], share * 0.6), c["orange"], warm * 0.38)
        self.pixels = [[mix(top, low, (y // 4 * 4 / max(self.h * self.n - 1, 1)) ** 1.6)] * (self.w * self.n)
                       for y in range(self.h * self.n)]

    def _dot(self, x, y, color, share=1.0, small=False):
        """One step wide and high. Small: one point only, whatever the picture is."""
        x, y = math.floor(x * self.n), math.floor(y * self.n)
        for row in range(y, y + (1 if small else self.n)):
            if 0 <= row < len(self.pixels):
                line = self.pixels[row]
                for column in range(x, x + (1 if small else self.n)):
                    if 0 <= column < len(line):
                        line[column] = color if share >= 1 else mix(line[column], color, share)

    def _area(self, left, right, top, bottom):
        """All points between these steps, for shapes that are round."""
        n = self.n
        for y in range(math.floor(top * n), math.floor(bottom * n) + 1):
            for x in range(math.floor(left * n), math.floor(right * n) + 1):
                yield x / n, y / n

    def _sky(self, t, sky, night, season):
        c = self.color
        clear = sky in ("clear", "season")
        if night and sky not in ("fog", "storm"):
            for i in range(self.w * self.h // (70 if clear else 260)):
                shine = 0.35 + 0.35 * math.sin(t * (0.6 + _chance(i, 3)) + i)
                self._dot(_chance(i, 1) * self.w, _chance(i, 2) * (self.h - 6), c["fg"], shine, True)
        if sky in ("clear", "season", "clouds"):
            x, y, r = self.w - max(12, self.w // 8), max(4, self.h // 4), min(4.2, self.h / 5)
            body = c["fg"] if night and not self.light else (247, 196, 72) if self.light else c["yellow"]
            for dx, dy in self._area(-8, 8, -7, 7):
                d = math.hypot(dx, dy)
                if d <= r and not (night and math.hypot(dx - 2.2, dy + 1.2) <= r * 0.9):
                    self._dot(x + dx, y + dy, body, 1, True)
                elif not night and r < d <= r + 3:
                    self._dot(x + dx, y + dy, body, 0.24 * (1 - (d - r) / 3) * (1 + 0.3 * math.sin(t * 1.5)), True)
        count = {"clouds": self.w // 22 + 1, "rain": self.w // 16 + 1, "storm": self.w // 13 + 1, "snow": self.w // 18 + 1,
                 "season": 1, "clear": 1}.get(sky, 0)
        tone = mix(c["bg"], c["fg_dim"], 0.24 if sky in ("storm", "rain") else 0.4)
        for i in range(count):
            size = 5 + _chance(i, 11) * 6
            span = self.w + 40
            x = (_chance(i, 12) * span + (i * span / max(count, 1)) + t * (0.5 + _chance(i, 13))) % span - 20
            y = 1.5 + _chance(i, 14) * max(self.h / 3 - 3, 1)
            for dx, dy, r in ((-0.7, 0.5, 0.5), (0, 0, 0.75), (0.75, 0.45, 0.55), (0.1, 0.7, 0.7)):
                r *= size * 0.55
                for px, py in self._area(-r, r, -r / 1.6, r / 1.6):
                    if px * px + (py * 1.6) ** 2 <= r * r:
                        self._dot(x + dx * size + px, y + dy * 3 + py, tone, 0.75, True)
        if sky == "storm" and _chance(int(t * 6), 5) > 0.94:
            x = _chance(int(t * 6), 6) * self.w
            for y in range(3 * self.n, (self.h - 2) * self.n):
                x += (_chance(int(t * 6), y) - 0.5) * 3 / self.n
                self._dot(x, y / self.n, c["yellow"], 1, True)
                self._dot(x + 1 / self.n, y / self.n, c["fg"], 0.7, True)

    def _ground(self, ground, season, sky):
        c = self.color
        tone = {"spring": c["green"], "summer": c["green"], "autumn": c["orange"], "winter": c["muted"]}[season]
        tone = mix(c["bg"], tone, 0.42)
        if sky == "snow" or (sky == "season" and season == "winter"):
            tone = (255, 255, 255) if self.light else mix(c["bg"], c["fg"], 0.8)
        for point in range(self.w * self.n):
            x = point / self.n
            for y in range(ground * self.n, self.h * self.n):
                self._dot(x, y / self.n, tone if y > ground * self.n or _chance(point, 21) > 0.3 else mix(tone, c["bg"], 0.35), 1, True)
        for x in range(self.w):
            if season in ("spring", "summer") and _chance(x, 22) > 0.93 and sky != "snow":
                self._dot(x, ground - 1, c["pink"] if season == "spring" else c["yellow"], 0.8)

    def _falling(self, t, sky, season, ground, night):
        c, area = self.color, self.w * self.h
        flake = c["blue"] if self.light else c["fg"]
        if sky in ("rain", "storm"):
            for i in range(area // (26 if sky == "storm" else 38)):
                speed = 20 + _chance(i, 31) * 10
                turn = t * speed + _chance(i, 32) * ground
                y = turn % ground
                x = (_chance(i, 33, turn // ground) * self.w - y * 0.25) % self.w
                for part in range(2 * self.n):
                    self._dot(x + part * 0.25 / self.n, y - part / self.n, c["blue"], 0.75 - 0.35 * part / self.n, True)
                if y > ground - 1.5:
                    self._dot(x - 1, ground - 1, c["cyan"], 0.5, True)
                    self._dot(x + 1, ground - 1, c["cyan"], 0.5, True)
        elif sky == "snow" or (sky == "season" and season == "winter"):
            for i in range(area // (45 if sky == "snow" else 110)):
                speed = 1.6 + _chance(i, 41) * 2.6
                y = (t * speed + _chance(i, 42) * ground) % ground
                x = _chance(i, 43) * self.w + math.sin(t * 0.7 + i) * 2.5 + t * 0.4
                near = _chance(i, 44)
                self._dot(x % self.w, y, flake, 0.45 + 0.5 * near, near < 0.75)
        elif sky == "fog":
            # Soft anyway, so large steps are enough: four beside each other share one shade.
            for y in range(self.h):
                shades = [max(0.0, 0.16 + 0.09 * (math.sin(x / 9 + t * 0.35 + y * 0.9) + math.sin(x / 17 - t * 0.2 + y * 0.4)))
                          for x in range(0, self.w, 4)]
                for line in self.pixels[y * self.n:(y + 1) * self.n]:
                    base, wide = line[0], 4 * self.n
                    plain = [color for shade in shades for color in [mix(base, c["fg_dim"], shade)] * wide][:len(line)]
                    line[:] = [new if old == base else old for old, new in zip(line, plain)]
        elif sky in ("season", "clear"):
            if season == "summer" and night or season == "summer" and sky == "season":
                for i in range(self.w // 12 + 2):
                    glow = max(0.0, math.sin(t * 1.4 + i * 2.1))
                    self._dot(_chance(i, 51) * self.w + math.sin(t * 0.5 + i) * 6, ground - 2 - _chance(i, 52) * self.h * 0.5
                              + math.cos(t * 0.6 + i) * 2, c["yellow" if night else "pink"], glow * 0.9, True)
            elif season in ("spring", "autumn"):
                colors = [c["pink"], mix(c["pink"], c["fg"], 0.4)] if season == "spring" else [c["orange"], c["red"], c["yellow"]]
                for i in range(area // 150):
                    y = (t * (2 + _chance(i, 61) * 2) + _chance(i, 62) * ground) % ground
                    x = (_chance(i, 63) * self.w + math.sin(t * 1.1 + i) * 4 + t * 1.5) % self.w
                    self._dot(x, y, colors[i % len(colors)], 0.85)

    def _place_cat(self, t, cat, sky, ground):
        c = self.color
        if isinstance(cat, str):
            cat = Cat(cat, self.w)
        rows, mirror, left, hop, head = cat.picture(t)
        name, width, height = cat.mood, max(map(len, rows)), len(rows)
        if self.h < 16 or self.w < 25:
            return
        if self.fine:
            # Always at the edge of a character, see face_details.
            hop = round(hop / 2) * 2
        top = ground - height + 1 - hop
        # A light theme has dark colours for its text. The cat stays ginger.
        fur = (236, 142, 66) if self.light else c["orange"]
        tones = {"#": fur, "T": mix(fur, (0, 0, 0), 0.14), "s": mix(fur, (214, 72, 60), 0.4), "w": mix(fur, (255, 246, 238), 0.8),
                 "o": (24, 26, 34), "*": (250, 250, 255), "h": mix(fur, (255, 246, 238), 0.6), "-": mix(fur, (24, 26, 34), 0.6), "p": (244, 138, 170), "c": c["accent"]}
        if sky == "snow":
            tones["c"] = c["red"]
        n = self.n
        for y, row in enumerate(face_details(smooth(rows)) if self.fine else rows):
            for x, mark in enumerate(row):
                if mark in tones:
                    self._dot(left + (width - 1 / n - x / n if mirror else x / n), top + y / n, tones[mark], 1, True)
        if sky in ("rain", "storm") and top >= 5:
            for x, y in self._area(-7, 7, 0, 3):
                arc = 4 - math.sqrt(max(0, 49 - x * x)) * 0.57
                if arc - 0.5 <= y < 3 + 0.6 * abs(math.sin((x + 7) * math.pi / 3)):
                    self._dot(head + x, top - 5 + y, (230, 80, 96) if int(x + 7) // 3 % 2 else (250, 246, 240), 1, True)
            for y in range(4 * n):
                self._dot(head, top - 2 + y / n, c["muted"], 1, True)
        if name == "work" and cat.pose == "sit":
            # A small computer whose light moves over the screen.
            desk = left - 13 if mirror else left + 18
            for y in range(5):
                for x in range(9):
                    edge = y in (0, 4) or x in (0, 8)
                    on = _chance(x, y, int(t * 3)) > 0.45
                    self._dot(desk + 1 + x, ground - 6 + y, c["muted"] if edge else c["green"] if on else c["bg"])
            for x in range(11):
                self._dot(desk + x, ground - 1, c["fg_dim"])
        marks = {"sleep": "zZ", "tired": "..", "dance": "♪♫", "happy": "♥♥", "run": "", "work": ""}.get(name, "")
        if name in ("sleep", "tired", "dance") and cat.pose not in ("sleep", "sit"):
            marks = ""
        for i, mark in enumerate(marks):
            rise = (t * 0.8 + i * 0.5) % 1
            self.write(head + 6 + i * 3, int((top - 1 - rise * 5) / 2) + (0 if name != "sleep" else 1), mark,
                       c["pink" if name == "happy" else "accent"])

    def write(self, x, y, mark, color):
        if 0 <= x < self.w and 0 <= y < self.h // 2:
            self.text[y, int(x)] = (mark, color)

    def _cell(self, row, x):
        """The two colours that fit best to the points of one character, and the character."""
        x *= 2
        one, two, three, four = self.pixels[row * 4:row * 4 + 4]
        first = one[x]
        if first == one[x + 1] == two[x] == two[x + 1] == three[x] == three[x + 1] == four[x] == four[x + 1]:
            return " ", None, first
        points = [one[x], one[x + 1], two[x], two[x + 1], three[x], three[x + 1], four[x], four[x + 1]]
        if self.fine != "octant":
            points = [mix(points[i], points[i + 2], 0.5) for i in (0, 1, 4, 5)]
        first = points[0]
        if points.count(first) == len(points):
            return " ", None, first
        count = collections.Counter(points).most_common()
        a = count[0][0]
        b = max(count[1:], key=lambda item: item[1] * _distance(a, item[0]))[0]
        # Hardly a difference, as in the sky: one colour is enough.
        if _distance(a, b) < 900:
            return " ", None, tuple(sum(p[i] for p in points) // len(points) for i in range(3))
        # Points of a third colour go to the one that is closer.
        bits = sum(1 << i for i, p in enumerate(points) if p == b or p != a and _distance(p, b) < _distance(p, a))
        return (OCTANTS if self.fine == "octant" else QUADRANTS)[bits], b, a

    def _fine_lines(self):
        result = []
        for row in range(self.h // 2):
            out, front, back = [], None, None
            for x in range(self.w):
                mark, a, b = self._cell(row, x)
                if (row, x) in self.text:
                    mark, a = self.text[row, x]
                if a is not None and a != front:
                    out.append("\x1b[38;2;%d;%d;%dm" % a)
                    front = a
                if b != back:
                    out.append("\x1b[48;2;%d;%d;%dm" % b)
                    back = b
                out.append(mark)
            result.append("".join(out) + "\x1b[0m")
        return result

    def lines(self):
        if self.fine:
            return self._fine_lines()
        result = []
        for row in range(self.h // 2):
            upper, lower, out, last = self.pixels[row * 2], self.pixels[row * 2 + 1], [], None
            for x in range(self.w):
                a, b = upper[x], lower[x]
                mark = "▀"
                if (row, x) in self.text:
                    (mark, a), b = self.text[row, x], mix(a, b, 0.5)
                elif a == b:
                    mark = " "
                    a = last[0] if last else a
                if (a, b) != last:
                    if last is None or a != last[0]:
                        out.append("\x1b[38;2;%d;%d;%dm" % a)
                    if last is None or b != last[1]:
                        out.append("\x1b[48;2;%d;%d;%dm" % b)
                    last = (a, b)
                out.append(mark)
            result.append("".join(out) + "\x1b[0m")
        return result
