"""`noctra scene`: small worlds that fill the window and answer the mouse. Also the screensaver.

Two points share one character, as in scene.py. A point is one number, 0xRRGGBB. Every world takes its colours from ramps that
are computed once, so a picture costs little more than looking them up.
"""
import functools
import math
import os
import random
import re
import select
import signal
import sys
import termios
import time
import tty

import noctra_gadgets as look
import scene
import sensors
from noctra_gadgets import t

MOUSE = re.compile(r"\x1b\[<(\d{1,4});(\d{1,5});(\d{1,5})([Mm])")
POINTS = 14000  # More than this, and one point becomes two columns wide


def dark(name):
    """A colour of the theme that also works in the night. The ground of a light theme does not."""
    r, g, b = scene.rgb(look.PALETTE[name])
    while r + g + b > 150:
        r, g, b = r // 2, g // 2, b // 2
    return r, g, b


def tone(name):
    return scene.rgb(look.PALETTE[name]) if isinstance(name, str) else name


def number(color):
    return color[0] << 16 | color[1] << 8 | color[2]


def ramp(*stops, steps=64):
    """Numbers of colours from the first stop to the last one."""
    stops, out = [tone(one) for one in stops], []
    for i in range(steps):
        place = i / (steps - 1) * (len(stops) - 1)
        low = min(int(place), len(stops) - 2)
        out.append(number(scene.mix(stops[low], stops[low + 1], place - low)))
    return out


def shade(color, share):
    """A number made darker or lighter."""
    parts = (color >> 16, color >> 8 & 255, color & 255)
    return number(tuple(min(int(one * share), 255) for one in parts))


def blend(a, b, share):
    return number(scene.mix((a >> 16, a >> 8 & 255, a & 255), (b >> 16, b >> 8 & 255, b & 255), share))


class World:
    """`points` is the picture, line by line. `marks` are characters on top of it."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.points, self.marks = [0] * (w * h), {}
        self.mouse, self.seen = None, -9.0
        self.now = 0.0
        self.random = random.Random()
        self.build()

    def build(self):
        pass

    def near(self):
        """Where the mouse is, as long as it moved a short while ago."""
        return self.mouse if self.now - self.seen < 4 else None

    def move(self, x, y):
        old, self.mouse, self.seen = self.near(), (x, y), self.now
        self.moved(x, y, *(old or (x, y)))

    def moved(self, x, y, from_x, from_y):
        pass

    def press(self, x, y):
        pass

    def put(self, x, y, color, share=1.0):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            i = y * self.w + x
            self.points[i] = color if share >= 1 else blend(self.points[i], color, share)

    def stars(self, count, low=1.0):
        """Fixed stars that twinkle: place, colour, speed and start."""
        colors = [number(tone(one)) for one in ("fg", "fg_dim", "blue", "yellow")]
        return [(self.random.randrange(self.w), self.random.randrange(max(int(self.h * low), 1)), self.random.choice(colors), self.random.uniform(0.4, 1.6),
                 self.random.uniform(0, 7)) for _ in range(count)]

    def twinkle(self, stars):
        for x, y, color, pace, start in stars:
            self.put(x, y, color, 0.45 + 0.4 * math.sin(self.now * pace + start))


class Pond(World):
    """Water with real waves, koi that come for food, and lilies."""

    def build(self):
        w, h = self.w, self.h
        deep, sea = dark("bg"), scene.mix(dark("blue"), tone("cyan"), 0.25)
        self.ramps = [ramp(scene.mix(deep, (0, 0, 0), 0.3), scene.mix(deep, sea, 0.35 + 0.5 * y / h), tone("cyan"), (235, 250, 255), steps=64) for y in range(h)]
        self.a, self.b = [0.0] * (w * h), [0.0] * (w * h)
        self.food, self.rain = [], 0.0
        kinds = [("orange", "fg"), ("fg", "red"), ("yellow", "orange"), ("red", "fg"), ("fg", "orange")]
        self.fish = [self.koi(kinds[i % len(kinds)]) for i in range(max(3, min(w * h // 1400, 9)))]
        self.pads = []
        for _ in range(max(3, w * h // 1100)):
            r = self.random.uniform(2.5, 5.0)
            side = self.random.choice((0.12, 0.88))
            self.pads.append((min(max(self.random.gauss(side, 0.09), 0.03), 0.97) * w, self.random.uniform(0.05, 0.95) * h, r, self.random.uniform(0, 6.3), self.random.random() < 0.4))

    def koi(self, colors):
        x, y = self.random.uniform(0, self.w), self.random.uniform(0, self.h)
        return {"x": x, "y": y, "way": self.random.uniform(0, 6.3), "pace": 5.0, "aim": (self.w / 2, self.h / 2), "until": 0.0, "back": [(x, y)] * 12,
                "colors": [number(tone(one)) for one in colors], "spots": [self.random.random() < 0.4 for _ in range(12)]}

    def drop(self, x, y, force, size=1):
        x, y = int(x), int(y)
        for j in range(max(y - size, 1), min(y + size + 1, self.h - 1)):
            for i in range(max(x - size, 1), min(x + size + 1, self.w - 1)):
                self.a[j * self.w + i] += force

    def moved(self, x, y, from_x, from_y):
        steps = max(1, min(int(math.hypot(x - from_x, y - from_y) / 2), 30))
        for i in range(1, steps + 1):
            self.drop(from_x + (x - from_x) * i / steps, from_y + (y - from_y) * i / steps, 7)

    def press(self, x, y):
        self.drop(x, y, 60, 2)
        self.food = [*self.food, [x, y, self.now]][-12:]

    def step(self, past):
        w, h = self.w, self.h
        for _ in range(2):
            a, b = self.a, self.b
            inner = [((left + right + up + down) * 0.5 - old) * 0.975
                     for left, right, up, down, old in zip(a[w - 1:], a[w + 1:], a, a[2 * w:], b[w:w * (h - 1)])]
            new = [0.0] * w + inner + [0.0] * w
            # The edge does not send waves to the other side.
            new[::w] = new[w - 1::w] = [0.0] * h
            self.a, self.b = new, a
        if self.now > self.rain:
            self.rain = self.now + self.random.uniform(0.4, 2.5)
            self.drop(self.random.randrange(w), self.random.randrange(h), 22)
        self.food = [one for one in self.food if self.now - one[2] < 14]
        for one in self.fish:
            self.swim(one, past)

    def swim(self, one, past):
        food = min(self.food, key=lambda f: math.hypot(f[0] - one["x"], f[1] - one["y"]), default=None)
        pace = 5.0
        if food:
            one["aim"], pace = (food[0], food[1]), 13.0
            if math.hypot(food[0] - one["x"], food[1] - one["y"]) < 2:
                self.food.remove(food)
                self.drop(one["x"], one["y"], 25)
        elif self.now > one["until"]:
            one["aim"] = (self.random.uniform(0.08, 0.92) * self.w, self.random.uniform(0.1, 0.9) * self.h)
            one["until"] = self.now + self.random.uniform(4, 10)
        # They keep a little distance to each other.
        for other in self.fish:
            dx, dy = one["x"] - other["x"], one["y"] - other["y"]
            far = math.hypot(dx, dy)
            if 0 < far < 7:
                one["x"] += dx / far * past * 6
                one["y"] += dy / far * past * 6
        wanted = math.atan2(one["aim"][1] - one["y"], one["aim"][0] - one["x"])
        turn = (wanted - one["way"] + math.pi) % (2 * math.pi) - math.pi
        one["way"] += min(max(turn, -2.2 * past), 2.2 * past) + math.sin(self.now * 7 + one["x"] * 0.1) * 0.03
        one["pace"] += (pace - one["pace"]) * min(past * 2, 1)
        one["x"] = min(max(one["x"] + math.cos(one["way"]) * one["pace"] * past, 0), self.w - 1)
        one["y"] = min(max(one["y"] + math.sin(one["way"]) * one["pace"] * past, 0), self.h - 1)
        # The body follows the head, each piece at a fixed distance to the one before.
        back = [(one["x"], one["y"])]
        for x, y in one["back"][1:]:
            dx, dy = x - back[-1][0], y - back[-1][1]
            far = math.hypot(dx, dy) or 1
            back.append((back[-1][0] + dx / far * 0.9, back[-1][1] + dy / far * 0.9) if far > 0.9 else (x, y))
        one["back"] = back

    def draw(self):
        w, a = self.w, self.a
        points = []
        for y, colors in enumerate(self.ramps):
            row = a[y * w:y * w + w]
            # The slope of the water decides how much light comes back.
            points += [colors[20 if -0.05 < (s := left - right) < 0.05 else min(max(int(20 + s * 2.2), 0), 63)] for left, right in zip([0.0] + row, row[1:] + [0.0])]
        self.points = points
        for one in self.fish:
            main, spot = one["colors"]
            for i, (x, y) in reversed(list(enumerate(one["back"]))):
                thick = (0.9, 1.3, 1.5, 1.5, 1.4, 1.2, 1.0, 0.8, 0.5, 0.5, 1.0, 1.3)[i]
                color = spot if one["spots"][i] else main
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        if math.hypot(dx, dy) <= thick - 0.25:
                            self.put(x + dx, y + dy, color, 0.8 if i < 9 else 0.45)
        for x, y, born in self.food:
            self.put(x, y, number(tone("yellow")))
        green, edge, pink = number(scene.mix(tone("green"), (10, 50, 30), 0.5)), number(scene.mix(tone("green"), (10, 50, 30), 0.25)), number(tone("pink"))
        for x, y, r, notch, flower in self.pads:
            x, y = x + math.sin(self.now * 0.5 + r) * 0.4, y + math.cos(self.now * 0.4 + notch) * 0.3
            for j in range(int(-r), int(r) + 1):
                for i in range(int(-r), int(r) + 1):
                    far = math.hypot(i, j)
                    if far <= r and (far < 0.8 or abs((math.atan2(j, i) - notch + math.pi) % (2 * math.pi) - math.pi) > 0.35):
                        self.put(x + i, y + j, edge if far > r - 1.1 else green)
            if flower:
                for i, j in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                    self.put(x + i, y + j, pink if i or j else number(tone("yellow")))


class Space(World):
    """A flight through the stars. The mouse steers, a click is a jump."""

    def build(self):
        w, h = self.w, self.h
        self.x, self.y, self.jump = w / 2, h / 2, 0.0
        self.flying = [self.star(self.random.uniform(0.05, 1)) for _ in range(min(w * h // 28, 420))]
        # Clouds from a few waves that do not repeat.
        colors = ramp(dark("bg"), dark("bg"), scene.mix(dark("bg"), tone("purple"), 0.22), scene.mix(dark("bg"), tone("pink"), 0.22))
        s = [self.random.uniform(0, 6.3) for _ in range(6)]
        size = 60 / max(w, 60)
        self.clouds = []
        for y in range(h):
            for x in range(w):
                u, v = x * size * 0.1, y * size * 0.1
                value = math.sin(u + s[0] + math.sin(v * 1.3 + s[1])) + math.sin(v * 1.7 + s[2] + math.sin(u * 0.9 + s[3]) * 1.4) + 0.4 * math.sin(u * 3.1 + v * 2.3 + s[4])
                self.clouds.append(colors[min(max(int((value + 1.2) * 18), 0), 63)])
        self.colors = [ramp(dark("bg"), one, steps=32) for one in ("fg", "fg", "blue", "yellow", "purple")]

    def star(self, z):
        return [self.random.uniform(-1, 1), self.random.uniform(-1, 1), z, self.random.randrange(5)]

    def press(self, x, y):
        self.jump = 1.0

    def step(self, past):
        aim = self.near() or (self.w / 2 + math.sin(self.now * 0.2) * self.w * 0.12, self.h / 2 + math.cos(self.now * 0.16) * self.h * 0.12)
        self.x += (aim[0] - self.x) * min(past * 2.5, 1)
        self.y += (aim[1] - self.y) * min(past * 2.5, 1)
        self.jump = max(self.jump - past * 0.55, 0)
        self.pace = 0.16 + self.jump * 1.5
        for i, one in enumerate(self.flying):
            one[2] -= self.pace * past
            if one[2] <= 0.03:
                self.flying[i] = self.star(1.0)

    def draw(self):
        self.points = self.clouds[:]
        size = max(self.w, self.h) * 0.45
        tail = 0.012 + self.jump * 0.13
        for x, y, z, kind in self.flying:
            light = self.colors[kind][min(int((1.05 - z) * 34), 31)]
            px, py = self.x + x / z * size * 0.5, self.y + y / z * size * 0.5
            far = z + tail
            qx, qy = self.x + x / far * size * 0.5, self.y + y / far * size * 0.5
            steps = min(int(max(abs(px - qx), abs(py - qy))) + 1, 40)
            for i in range(steps):
                share = i / steps
                self.put(px + (qx - px) * share, py + (qy - py) * share, light, 1 - share * 0.85)


class Fire(World):
    """A camp fire. The mouse is the wind and lights what it touches."""

    def build(self):
        w, h = self.w, self.h
        self.heat, self.wind = [0.0] * (w * h), 0.0
        night = dark("bg")
        self.colors = ramp(night, scene.mix(night, (120, 20, 10), 0.6), (200, 50, 15), (255, 130, 30), (255, 215, 90), (255, 250, 220))
        self.cold = [self.random.random() * 4.2 * 50 / max(h, 24) for _ in range(w * 7 + 977)]
        self.sparks, self.back = [], self.stars(w * h // 130, 0.6)

    def moved(self, x, y, from_x, from_y):
        self.wind = min(max(self.wind + (x - from_x) * 0.12, -2.5), 2.5)
        self.hot(x, y, 26, 1)

    def press(self, x, y):
        self.hot(x, y, 75, 3)
        for _ in range(26):
            self.spark(x, y, 16)

    def hot(self, x, y, value, size):
        for j in range(max(int(y) - size, 0), min(int(y) + size + 1, self.h)):
            for i in range(max(int(x) - size, 0), min(int(x) + size + 1, self.w)):
                place = j * self.w + i
                self.heat[place] = max(self.heat[place], value)

    def spark(self, x, y, force):
        self.sparks.append([x, y, self.random.gauss(0, force * 0.5), -self.random.uniform(force * 0.5, force * 1.4), self.random.uniform(0.6, 1.8)])

    def step(self, past):
        w, h = self.w, self.h
        self.wind *= 0.97
        middle, half = w / 2, max(w * 0.17, 8)
        for x in range(w):
            share = 1 - abs(x - middle) / half
            value = (30 + 45 * min(share * 2, 1)) * self.random.uniform(0.55, 1.15) if share > 0 else 0.0
            self.heat[(h - 3) * w + x] = value
            self.heat[(h - 2) * w + x] = self.heat[(h - 1) * w + x] = value * 0.9
        # Heat rises, spreads and cools down. The wind decides from which side it comes.
        lean = int(math.floor(self.wind + self.random.random()))
        for _ in range(2):
            heat = self.heat + [0.0] * (3 * w + 4)
            start = self.random.randrange(len(self.cold) - w)
            cold = (self.cold[start:] + self.cold * (w * h // len(self.cold) + 1))
            low = w - lean
            self.heat = [value if (value := (a + b + c + d * 2) * 0.2 - loss) > 0 else 0.0
                         for a, b, c, d, loss in zip(heat[low - 1:], heat[low:], heat[low + 1:], heat[2 * w:], cold)][:w * h]
        if self.random.random() < past * 9:
            self.spark(middle + self.random.uniform(-half, half) * 0.5, h - 6, 9)
        for one in self.sparks:
            one[0] += (one[2] + self.wind * 7) * past
            one[1] += one[3] * past
            one[2] += self.random.gauss(0, 20) * past
            one[4] -= past
        self.sparks = [one for one in self.sparks if one[4] > 0][-160:]

    def draw(self):
        colors = self.colors
        self.points = [colors[int(value) if value < 63 else 63] for value in self.heat]
        empty = colors[0]
        for x, y, color, pace, start in self.back:
            if self.points[y * self.w + x] == empty:
                self.put(x, y, color, 0.3 + 0.25 * math.sin(self.now * pace + start))
        hot = number(tone("orange"))
        for x, y, _, _, life in self.sparks:
            self.put(x, y, hot, min(life, 1))
        # Two logs, glowing at the top.
        middle, half = self.w // 2, int(max(self.w * 0.17, 8)) + 2
        for x in range(-half, half + 1):
            for up in range(3):
                glow = 0.5 + 0.5 * math.sin(self.now * 2 + x * 0.7) if up == 2 else 0
                self.put(middle + x, self.h - 1 - up, number(scene.mix((46, 28, 20) if (x // 5 + up) % 2 else (62, 38, 26), (220, 80, 20), glow * 0.6)))


class Fireworks(World):
    """Over a town at night. A click sends one up to where you point."""

    def build(self):
        w, h = self.w, self.h
        self.sky = [one for one in ramp(dark("bg"), scene.mix(dark("bg"), tone("purple"), 0.18), steps=max(h, 2))[:h] for _ in range(w)]
        self.back = self.stars(w * h // 120, 0.7)
        self.rockets, self.sparks, self.next = [], [], 0.0
        self.town, x = [], 0
        while x < w:
            wide, high = self.random.randint(4, 9), self.random.uniform(0.07, 0.2)
            self.town.append((x, wide, int(h * high) + 1, self.random.randrange(1000)))
            x += wide
        self.colors = [number(tone(one)) for one in ("red", "orange", "yellow", "green", "cyan", "blue", "purple", "pink")]

    def press(self, x, y):
        self.launch(x, y)

    def launch(self, x, y):
        y = min(y, self.h * 0.72)
        start = min(max(x + self.random.uniform(-0.1, 0.1) * self.w, 0), self.w - 1)
        self.rockets.append([start, self.h * 0.9, x, y, 0.0, self.random.choice(self.colors)])

    def burst(self, x, y, color):
        kind, size = self.random.randrange(4), self.random.uniform(0.75, 1.15) * min(self.w, self.h * 1.3) * 0.34
        second = self.random.choice(self.colors)
        count = 90 if kind != 1 else 60
        for i in range(count):
            way = i / count * 2 * math.pi
            force = size * {0: math.sqrt(self.random.random()), 1: 1.0, 2: self.random.choice((0.5, 1.0)), 3: 0.75 + 0.35 * math.sin(way * 5)}[kind]
            tint = second if kind == 2 and force < size * 0.7 else color
            self.sparks.append([x, y, math.cos(way) * force, math.sin(way) * force, self.random.uniform(1.1, 2.0), tint])
        self.sparks = self.sparks[-900:]

    def step(self, past):
        if self.now > self.next:
            self.next = self.now + self.random.uniform(0.5, 2.2)
            self.launch(self.random.uniform(0.1, 0.9) * self.w, self.random.uniform(0.1, 0.5) * self.h)
        stay = []
        for one in self.rockets:
            one[4] += past * 1.15
            if one[4] >= 1:
                self.burst(one[2], one[3], one[5])
            else:
                stay.append(one)
        self.rockets = stay
        slower = 0.1 ** past
        for one in self.sparks:
            one[0] += one[2] * past
            one[1] += one[3] * past
            one[2] *= slower
            one[3] = one[3] * slower + 7 * past
            one[4] -= past
        self.sparks = [one for one in self.sparks if one[4] > 0]

    def draw(self):
        self.points = self.sky[:]
        self.twinkle(self.back)
        white = number((255, 250, 230))
        for start, ground, x, y, share, color in self.rockets:
            for i in range(7):
                place = 1 - (1 - max(share - i * 0.018, 0)) ** 2
                self.put(start + (x - start) * place, ground + (y - ground) * place, white if i < 2 else color, 1 - i * 0.13)
        for x, y, dx, dy, life, color in self.sparks:
            light = min(life * 1.1, 1)
            self.put(x - dx * 0.05, y - dy * 0.05, color, light * 0.45)
            self.put(x, y, white if life > 1.6 else color, light)
        flash = min(len(self.sparks) / 500, 1)
        wall = number(scene.mix((8, 9, 16), (60, 50, 70), flash * 0.5))
        lamp = number(scene.mix(tone("yellow"), (40, 30, 20), 0.35))
        for left, wide, high, seed in self.town:
            for y in range(self.h - high, self.h):
                for x in range(left, left + wide):
                    lit = (x - left) % 2 == 1 and (self.h - y) % 3 == 2 and scene._chance(seed, x, y) < 0.35 and x < left + wide - 1
                    self.put(x, y, lamp if lit else wall)


class Aurora(World):
    """Northern lights above a lake. Fireflies gather around the mouse, a click is a shooting star."""

    def build(self):
        w, h = self.w, self.h
        night = dark("bg")
        self.lake = int(h * 0.78)
        self.back = self.stars(w * h // 90, 0.75)
        self.skies = [ramp(scene.mix(night, tone("purple"), 0.10 * (1 - y / h)), scene.mix(night, tone("purple"), 0.45), tone("green"), scene.mix(tone("cyan"), (255, 255, 255), 0.45)) for y in range(h)]
        s = [self.random.uniform(0, 6.3) for _ in range(4)]
        size = 100 / max(w, 1)
        self.hills = [int(self.lake - h * (0.07 + 0.05 * math.sin(x * size * 0.07 + s[0]) + 0.035 * math.sin(x * size * 0.19 + s[1]) + 0.01 * math.sin(x * size * 0.6 + s[2]))) for x in range(w)]
        self.flies = [[self.random.uniform(0, w), self.random.uniform(0.6, 0.95) * h, 0.0, 0.0, self.random.uniform(0, 6.3)] for _ in range(max(8, min(w // 5, 34)))]
        self.falling = []
        # How bright a curtain is at which distance above its lower edge.
        reach = max(h * 0.5, 4)
        self.fall = [0.0] * h + [min((d + 1) / 2, 1) * (1 - d / reach) ** 1.6 * 46 if d < reach else 0.0 for d in range(h + 1)]

    def press(self, x, y):
        self.falling.append([x, min(y, self.lake - 2), self.random.choice((-1, 1)) * self.w * 0.45, self.h * 0.22, 1.0])

    def step(self, past):
        goal = self.near()
        for i, one in enumerate(self.flies):
            if goal:
                way = self.now * 1.3 + one[4]
                aim = goal[0] + math.cos(way) * (3 + i % 5 * 1.6), goal[1] + math.sin(way * 1.3) * (2 + i % 4 * 1.4)
                one[2] += (aim[0] - one[0]) * past * 5
                one[3] += (aim[1] - one[1]) * past * 5
            one[2] += self.random.gauss(0, 26) * past
            one[3] += self.random.gauss(0, 15) * past + (self.h * 0.8 - one[1]) * past * (0 if goal else 0.25)
            one[2] *= 0.04 ** past if goal else 0.3 ** past
            one[3] *= 0.04 ** past if goal else 0.3 ** past
            one[0] = (one[0] + one[2] * past) % self.w
            one[1] = min(max(one[1] + one[3] * past, 0), self.h - 1)
        if self.random.random() < past * 0.06:
            self.press(self.random.uniform(0.2, 0.8) * self.w, self.random.uniform(0.02, 0.3) * self.h)
        for one in self.falling:
            one[0] += one[2] * past
            one[1] += one[3] * past
            one[4] -= past * 1.4
        self.falling = [one for one in self.falling if one[4] > 0]

    def draw(self):
        w, h, now = self.w, self.h, self.now
        size, curtains = 100 / max(w, 1), []
        for k, (base, pace) in enumerate(((0.60, 0.21), (0.42, -0.16))):
            edges = []
            for x in range(w):
                u = x * size
                edge = base + 0.10 * math.sin(u * 0.045 + now * pace + k * 2) + 0.05 * math.sin(u * 0.11 - now * pace * 1.7) + 0.015 * math.sin(u * 0.5 + now * 0.9)
                light = (0.62 + 0.38 * math.sin(u * 0.06 - now * 0.3 + k)) * (0.8 + 0.2 * math.sin(u * 0.9 + now * 1.6 + k * 4))
                edges.append((int(edge * h) + h, light))
            curtains.append(edges)
        fall, points = self.fall, []
        for y in range(self.lake):
            colors = self.skies[y]
            points += [colors[min(int(fall[a - y] * p + fall[b - y] * q), 63)] for (a, p), (b, q) in zip(*curtains)]
        self.points = points + [0] * (w * (h - self.lake))
        for x, y, color, pace, start in self.back:
            if y < self.lake:
                self.put(x, y, color, 0.35 + 0.3 * math.sin(now * pace + start))
        for x, y, dx, dy, life in self.falling:
            for i in range(12):
                self.put(x - dx * i * 0.012, y - dy * i * 0.012, 0xffffff, max(life - i * 0.08, 0))
        hill = number(scene.mix(dark("bg"), (0, 0, 0), 0.55))
        for x, top in enumerate(self.hills):
            for y in range(max(top, 0), self.lake):
                self.points[y * w + x] = hill
        # The lake is the sky upside down, darker and a little restless.
        for y in range(self.lake, h):
            source = max(self.lake - 1 - int((y - self.lake) * 2.6), 0) * w
            move = round(math.sin(y * 1.7 + now * 1.8) * 1.3)
            row = self.points[source:source + w]
            self.points[y * w:y * w + w] = [shade_half(one) for one in row[-move:] + row[:-move]]
        glow = number(tone("yellow"))
        for x, y, _, _, start in self.flies:
            light = 0.55 + 0.45 * math.sin(now * 3 + start * 5)
            self.put(x, y, glow, max(light, 0.15))


@functools.lru_cache(4096)
def shade_half(color):
    return shade(color, 0.6)


class Code(World):
    """Characters that fall like rain. They keep away from the mouse, a click sends a ring through them."""
    SIGNS = "0123456789abcdefABCDEF<>[]{}()=+-*/%$#&|;:?!~^_λπΣΔΩ"

    def build(self):
        w, h = self.w, self.h // 2
        self.rows = h
        night = dark("bg")
        self.points = [number(night)] * (w * self.h)
        self.colors = ramp(night, scene.mix(night, tone("accent"), 0.55), tone("accent"), scene.mix(tone("accent"), (255, 255, 255), 0.85), steps=32)
        self.signs = [self.random.choice(self.SIGNS) for _ in range(w * h)]
        self.light = [0.0] * (w * h)
        self.drops = [[x, self.random.uniform(-h, h), self.random.uniform(6, 20)] for x in range(w) if self.random.random() < 0.8]
        self.rings = []

    def press(self, x, y):
        self.rings.append([x, y / 2, 0.0])

    def step(self, past):
        w, h = self.w, self.rows
        fade = 0.22 ** past
        self.light = [one * fade for one in self.light]
        for one in self.drops:
            before = int(one[1])
            one[1] += one[2] * past
            for y in range(max(before, 0), min(int(one[1]), h - 1) + 1):
                self.light[y * w + one[0]] = 1.0
                self.signs[y * w + one[0]] = self.random.choice(self.SIGNS)
            if one[1] > h:
                one[1], one[2] = self.random.uniform(-h * 0.6, 0), self.random.uniform(6, 20)
        for _ in range(w * h // 150):
            self.signs[self.random.randrange(w * h)] = self.random.choice(self.SIGNS)
        for one in self.rings:
            one[2] += past * 30
        self.rings = [one for one in self.rings if one[2] < w]

    def draw(self):
        w, colors, marks = self.w, self.colors, {}
        light = self.light
        for x, y, r in self.rings:
            light = light[:]
            for i in range(int(r * 7) + 8):
                way = i / (int(r * 7) + 8) * 2 * math.pi
                px, py = int(x + math.cos(way) * r), int(y + math.sin(way) * r / 2)
                if 0 <= px < w and 0 <= py < self.rows:
                    light[py * w + px] = max(1 - r / w, light[py * w + px])
        mouse = self.near()
        if mouse:
            light, x, y = light[:], mouse[0], mouse[1] / 2
            for j in range(max(int(y) - 5, 0), min(int(y) + 6, self.rows)):
                for i in range(max(int(x) - 11, 0), min(int(x) + 12, w)):
                    far = math.hypot((i - x) / 2, j - y)
                    if far < 5:
                        light[j * w + i] = light[j * w + i] * 0.12 if far < 4 else max(light[j * w + i], 0.7)
        for i, one in enumerate(light):
            if one > 0.04:
                marks[i] = (self.signs[i], colors[min(int(one * 31), 31)])
        self.marks = marks


WORLDS = {"pond": Pond, "space": Space, "fire": Fire, "fireworks": Fireworks, "aurora": Aurora, "code": Code}


# ── On the screen ────────────────────────────────────────────────────
@functools.lru_cache(8192)
def parts(color):
    return f"{color >> 16};{color >> 8 & 255};{color & 255}"


def settle(stdin):
    """Waits until the terminal has switched the mouse off. It answers in order, so nothing of the mouse follows the answer."""
    text, end = "", time.monotonic() + 1
    try:
        sys.stdout.write("\x1b[c")
        sys.stdout.flush()
        while not re.search(r"\x1b\[\?[0-9;]*c", text) and time.monotonic() < end:
            if select.select([stdin], [], [], 0.1)[0]:
                data = os.read(stdin, 4096)
                if not data:
                    return
                text = text[-64:] + data.decode("utf-8", "ignore")
    except (OSError, ValueError):
        pass  # The window is gone.


class Stage:
    def __init__(self, name, saver=False):
        self.name, self.saver = name, saver
        self.world, self.size, self.shown = None, None, []
        self.label = 0.0

    def resize(self, w, h):
        if self.size == (w, h) and self.world:
            return
        self.size, self.shown = (w, h), [None] * (w * h)
        # A very large window gets wider points instead of a busy processor. Falling characters need every column.
        self.wide = 2 if self.name != "code" and w * h * 2 > POINTS else 1
        self.world = WORLDS[self.name](max((w + self.wide - 1) // self.wide, 8), max(h * 2, 8))
        sys.stdout.write("\x1b[0m\x1b[2J")

    def choose(self, step):
        names = list(WORLDS)
        self.name = names[(names.index(self.name) + step) % len(names)]
        self.world, self.label = None, time.monotonic() + 2.5

    def cells(self):
        """One text for each character of the window: colours and sign."""
        w, h = self.size
        world = self.world
        inner = world.w
        out = []
        for y in range(h):
            top, low = world.points[y * 2 * inner:(y * 2 + 1) * inner], world.points[(y * 2 + 1) * inner:(y * 2 + 2) * inner]
            row = [(a, b, "▀") if a != b else (a, a, " ") for a, b in zip(top, low)]
            if self.wide == 2:
                row = [one for one in row for _ in (0, 1)]
            out += row[:w] + [(0, 0, " ")] * (w - len(row))
        for i, (sign, color) in world.marks.items():
            y, x = divmod(i, inner)
            if y < h and x < w:
                out[y * w + x] = (color, out[y * w + x][1], sign)
        if time.monotonic() < self.label and not self.saver:
            text = look.cut(f"  {t('scene_' + self.name)}   {t('scene_keys')}  ", w)
            if h > 2 and look.width(text) == len(text):
                start = (h - 2) * w + (w - len(text)) // 2
                fore, back = number(tone("fg")), number(tone("bg_alt"))
                out[start:start + len(text)] = [(fore, back, sign) for sign in text]
        return out

    def paint(self):
        w, _ = self.size
        new, old, out = self.cells(), self.shown, []
        fore = back = place = None
        for i, one in enumerate(new):
            if one == old[i]:
                continue
            if place != i or i % w == 0:
                out.append(f"\x1b[{i // w + 1};{i % w + 1}H")
            a, b, sign = one
            if b != back:
                out.append(f"\x1b[48;2;{parts(b)}m")
                back = b
            if a != fore and sign != " ":
                out.append(f"\x1b[38;2;{parts(a)}m")
                fore = a
            out.append(sign)
            place = i + 1
        self.shown = new
        if out:
            sys.stdout.write("\x1b[?2026h" + "".join(out) + "\x1b[0m\x1b[?2026l")
            sys.stdout.flush()

    def mouse(self, code, x, y, down):
        """The wheel and released buttons are no events for a world."""
        world = self.world
        x, y = (x - 1) // self.wide, (y - 1) * 2
        if code & 64 or not down or not (0 <= x < world.w and 0 <= y < world.h):
            return
        if code & 32:
            world.move(x, y)
        else:
            world.move(x, y)
            world.press(x, y)

    def key(self, key):
        """False ends it."""
        if key in ("q", "\x1b", "\x03", "\x04"):
            return False
        if key in ("\x1b[C", "\x1bOC", "l", "n", "\t"):
            self.choose(1)
        elif key in ("\x1b[D", "\x1bOD", "h", "p", "\x1b[Z"):
            self.choose(-1)
        elif key in (" ", "\r", "\n") and self.world:
            self.world.press(random.uniform(0.15, 0.85) * self.world.w, random.uniform(0.15, 0.7) * self.world.h)
        elif key in "123456":
            self.choose(int(key) - 1 - list(WORLDS).index(self.name))
        return True

    def advance(self, past):
        world = self.world
        world.now += past
        world.step(past)

    def run(self):
        stdin = sys.stdin.fileno()
        before = termios.tcgetattr(stdin)
        still = (look.THEME / "still").exists()
        for name in (signal.SIGTERM, signal.SIGHUP):
            signal.signal(name, lambda *_: sys.exit(0))
        battery = sensors.battery()
        calm = bool(os.environ.get("SSH_CONNECTION") or battery and battery[1] == "left")
        typed, begin = "", time.monotonic()
        last, self.label = begin, begin + 4
        try:
            tty.setcbreak(stdin)
            quiet = termios.tcgetattr(stdin)
            quiet[3] &= ~termios.ISIG
            termios.tcsetattr(stdin, termios.TCSADRAIN, quiet)
            sys.stdout.write("\x1b[?1049h\x1b[?25l\x1b[?7l\x1b[?1003h\x1b[?1006h")
            while True:
                now = time.monotonic()
                fresh = self.world is None
                self.resize(*os.get_terminal_size(sys.stdout.fileno()))
                if still:
                    # Animations are off: one picture, and it stays.
                    if fresh or self.world.now == 0:
                        for _ in range(60):
                            self.advance(0.06)
                else:
                    self.advance(min(now - last, 0.12))
                last = now
                self.world.draw()
                self.paint()
                spent = time.monotonic() - now
                # At most about half of one processor core.
                pause = 0.5 if still else max((0.14 if calm else 0.05) - spent, spent, 0.01)
                if select.select([stdin], [], [], pause)[0]:
                    data = os.read(stdin, 4096)
                    if not data:
                        return 0
                    typed += data.decode("utf-8", "ignore")
                    # The rest of an event can be on its way. Alone it is the key Esc.
                    while typed.endswith("\x1b") and select.select([stdin], [], [], 0.05)[0]:
                        data = os.read(stdin, 4096)
                        if not data:
                            return 0
                        typed += data.decode("utf-8", "ignore")
                    # Alt with an arrow is an arrow.
                    typed = re.sub(r"\x1b(?=\x1b\[[A-D])", "", typed)
                keys, typed = look.split_keys(typed)
                for key in keys:
                    event = MOUSE.fullmatch(key)
                    # Starting it is often the last key or a mouse that has not come to rest.
                    if self.saver:
                        if now - begin > 0.7:
                            return 0
                    elif event:
                        if self.world:
                            self.mouse(int(event[1]), int(event[2]), int(event[3]), event[4] == "M")
                    elif not self.key(key):
                        return 0
        finally:
            # Nothing may interrupt this, or the terminal stays as it is now.
            for name in (signal.SIGTERM, signal.SIGHUP):
                signal.signal(name, signal.SIG_IGN)
            sys.stdout.write("\x1b[?1003l\x1b[?1006l\x1b[?2026l\x1b[0m\x1b[?7h\x1b[?25h\x1b[?1049l")
            sys.stdout.flush()
            settle(stdin)
            # What the mouse still sent must not end up in the shell.
            termios.tcsetattr(stdin, termios.TCSAFLUSH, before)


def command(arguments):
    saver = arguments[:1] == ["--saver"]
    names = arguments[1:] if saver else arguments
    if arguments == ["list"]:
        for name in WORLDS:
            print(f"{name}\t{t('scene_' + name)}")
        return 0
    if len(names) > 1 or names and names[0] not in (*WORLDS, "random"):
        print("  " + t("scene_usage"), file=sys.stderr)
        return 2
    if not (sys.stdin.isatty() and sys.stdout.isatty()):
        print("  " + t("scene_usage"), file=sys.stderr)
        return 2
    name = names[0] if names else look.CONF.get("scene") if not saver else "random"
    if name not in WORLDS:
        name = random.choice(list(WORLDS)) if name == "random" else "pond"
    stage = Stage(name, saver)
    code = stage.run()
    if not saver and stage.name != look.CONF.get("scene"):
        sensors.setting("scene", stage.name)
    return code
