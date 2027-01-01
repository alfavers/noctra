"""The viewer of `noctra db`: tables on the left, rows on the right. Everything runs in one screen, questions in the background."""
import base64
import json
import os
import queue
import re
import select
import shutil
import signal
import subprocess
import sys
import termios
import threading
import time
import tty
from pathlib import Path

sys.path.insert(1, str(Path(__file__).resolve().parent.parent / "gadgets"))

import noctra_db as db
import noctra_gadgets as look
from noctra_agent import AgentError, single_line, t
from noctra_gadgets import between, cut, ink, pad, width
from sensors import clean

PAGE = 200
MOST = 100_000  # Rows in one file
WIDEST = 42
NUMBER = re.compile(r"-?\d+(\.\d+)?([eE][+-]?\d+)?")
UP, DOWN, RIGHT, LEFT = (("\x1b[A", "\x1bOA"), ("\x1b[B", "\x1bOB"), ("\x1b[C", "\x1bOC"), ("\x1b[D", "\x1bOD"))
ENTER, BACK = ("\r", "\n"), ("\x7f", "\x08")
SPIN = "⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏"


def cell(value):
    """One value in one line."""
    text = db.written(value)
    return clean(re.sub(r"\s*[\r\n]+\s*", " ⏎ ", text[:600]).replace("\t", " "), 300)


def shorter(keys, w):
    """Leaves out whole entries if there is no room: arrows and Enter first, they explain themselves. The way out stays."""
    parts = keys.split(" · ")
    while len(parts) > 1 and width(" · ".join(parts)) > w:
        parts.pop(0)
    return " · ".join(parts)


def widths(columns, rows):
    found = [min(max(width(clean(name)) + 3, 5), WIDEST) for name in columns]
    for row in rows:
        for i, value in enumerate(row[:len(found)]):
            if found[i] < WIDEST:
                found[i] = min(max(found[i], width(cell(value))), WIDEST)
    return found


def numbers(columns, rows):
    """Which columns hold only numbers. They stand on the right side."""
    return [any(row[i] is not None for row in rows) and all(row[i] is None or isinstance(row[i], str) and NUMBER.fullmatch(row[i]) for row in rows)
            for i in range(len(columns))]


def aligned(text, size, right):
    text = cut(text, size)
    return " " * (size - width(text)) + text if right else pad(text, size)


def plain(columns, rows, room):
    """A table for the command line. Without a terminal nothing is shortened or coloured."""
    shown = [[clean(re.sub(r"\s*[\r\n]+\s*", " ⏎ ", db.written(value)), 10_000 if not room else 300) for value in row] for row in rows]
    sizes = [max([width(clean(name)), *(width(row[i]) for row in shown)]) for i, name in enumerate(columns)]
    if room:
        sizes = [min(size, WIDEST) for size in sizes]
    right = numbers(columns, rows)
    paint = ink if room and not os.environ.get("NO_COLOR") else lambda _color, text, *_: text
    lines = ["  ".join(paint("accent", aligned(clean(name), sizes[i], right[i]), True) for i, name in enumerate(columns))]
    lines.append(paint("muted", "  ".join("─" * size for size in sizes)))
    for row, values in zip(shown, rows):
        lines.append("  ".join(paint("muted" if values[i] is None else "cyan" if right[i] else "fg", aligned(text, sizes[i], right[i])) for i, text in enumerate(row)))
    if room:
        lines = [look.fit(line.rstrip(), room) if width(line.rstrip()) > room else line.rstrip() for line in lines]
    return "\n".join(line.rstrip() for line in lines) if rows else "\n".join([*lines, t("db_empty")])


class View:
    def __init__(self, sources, source=None):
        self.sources, self.spot = sources, 0
        self.source = self.base = None
        self.shown, self.wide = [], 0
        self.answers, self.number, self.busy = queue.Queue(), 0, 0
        self.prompt, self.paste, self.history, self.past, self.back = None, False, [], None, 0
        self.note = ("", "")
        self.reset()
        if source:
            self.open(source)

    def reset(self):
        self.tables, self.at, self.words, self.links, self.trail = [], 0, "", None, []
        self.pane = "tables"
        self.empty()

    def empty(self):
        self.table, self.meta, self.names, self.rows, self.more = None, [], [], [], False
        self.row = self.column = self.left = self.top = 0
        self.order, self.down, self.search, self.sql, self.equal = None, False, "", "", []
        self.menu, self.pick, self.steps, self.wanted = [], 0, ([], []), (None, False)
        self.sizes, self.right, self.over, self.scroll = [], [], "", 0
        self.folds = (None, [])

    # ── Questions in the background ──────────────────────────────────
    def ask(self, question, then):
        """Only the newest question counts. An older one is ended."""
        if self.busy and self.base:
            self.base.stop()
        self.number += 1
        number, self.busy, self.note = self.number, time.monotonic(), ("", "")

        def work():
            try:
                self.answers.put((number, then, question(), None))
            except AgentError as error:
                self.answers.put((number, then, None, str(error)))
            except Exception as error:  # A surprise in one answer must not leave a silent screen behind.
                self.answers.put((number, then, None, t("db_failed", single_line(repr(error)))))
        threading.Thread(target=work, daemon=True).start()

    def listen(self):
        while not self.answers.empty():
            number, then, answer, error = self.answers.get()
            if number != self.number:
                continue
            self.busy = 0
            if error is not None:
                self.note = ("red", error)
                continue
            try:
                then(answer)
            except Exception as error:
                self.note = ("red", t("db_failed", single_line(repr(error))))

    def cancel(self):
        """The running question is ended, and its answer no longer counts."""
        if self.busy and self.base:
            self.base.stop()
        self.number += 1
        self.busy = 0
        self.wanted = self.order, self.down

    def open(self, source):
        self.source, self.base, self.past = source, None, db.Past(source)
        self.history = [*(one for one in self.past.kept if one not in self.past.asked), *self.past.asked]
        self.reset()

        def question():
            base = db.connect(source)
            return base, base.tables()

        def then(answer):
            self.base, self.tables = answer
            if self.base.hint:
                self.note = ("yellow", self.base.hint)
            if not self.tables:
                self.note = ("yellow", t("db_no_tables"))
        self.ask(question, then)

    def close(self):
        self.cancel()
        self.source, self.base, self.note = None, None, ("", "")
        self.reset()

    def visible(self):
        words = self.words.lower()
        return [one for one in self.tables if words in one["name"].lower()]

    def load(self, table=None, start=0, equal=(), **state):
        """The rows of a table from a place on. A new table begins at the top and unsorted.

        Another search or order counts only once its rows are here. Otherwise a file or the next page would not fit to the screen.
        """
        base, new = self.base, table is not None
        self.wanted = state.get("order", self.order), state.get("down", self.down)
        if new:
            self.empty()
            self.table, self.equal = table, list(equal)
        table, meta, equal = self.table, self.meta, self.equal
        words, order, down = (state.get(name, getattr(self, name)) for name in ("search", "order", "down"))

        def question():
            columns = meta or base.columns(table)
            names = [one["name"] for one in columns]
            keys = [one["name"] for one in columns if one["key"]]
            found, rows = base.page(table, names, words, order, down, PAGE, start, keys, equal)
            return columns, found or names, rows

        def then(answer):
            self.meta, self.names, rows = answer
            self.search, self.order, self.down = words, order, down
            self.rows = [*self.rows[:start], *rows] if start else rows
            self.more = len(rows) == PAGE
            if not start:
                self.row = self.top = 0
                self.over = ""
            self.fit_columns()
            if new:
                self.pane = "rows"
        self.ask(question, then)

    def run_sql(self, sql):
        base = self.base

        def then(answer):
            self.empty()
            self.trail = []
            self.sql, self.pane = sql, "rows"
            self.names, self.rows, more = answer
            self.fit_columns()
            if more:
                self.note = ("yellow", t("db_more", len(self.rows)))
        self.ask(lambda: base.query(sql), then)

    # ── From one table to the next ───────────────────────────────────
    PLACE = ("table", "meta", "names", "rows", "more", "row", "column", "left", "top", "order", "down", "search", "sql", "equal", "sizes", "right")

    def known(self, path):
        """The table of the list. SQLite and some MySQL servers do not care about the case of a name."""
        return next((one for same in (list, lambda names: [name.casefold() for name in names]) for one in self.tables if same(one["path"]) == same(path)), None)

    def connected(self):
        """What belongs to this row: the rows it points to, and the tables that point to it."""
        found, row = [], dict(zip(self.names, self.rows[self.row]))
        lower = {name.casefold(): value for name, value in row.items()}
        for link in self.links or []:
            for mine, other, own, far in (("from", "to", 0, 1), ("to", "from", 1, 0)):
                table = self.known(link[other])
                if self.known(link[mine]) is not self.table or not table:
                    continue
                equal = [(pair[far], row.get(pair[own], lower.get(pair[own].casefold()))) for pair in link["pairs"]]
                # A binary value of a server and a sign that was not understood cannot be asked for again.
                if all(value is not None and len(value) < 2000 and "\ufffd" not in str(value) for _, value in equal):
                    found.append({"out": mine == "from", "table": table, "equal": equal, "own": [pair[own] for pair in link["pairs"]], "count": None})
        return sorted(found, key=lambda one: not one["out"])

    def follow(self):
        """On a reference straight to its row, everywhere else to a list of all that is connected."""
        if not self.table:
            self.note = ("yellow", t("db_links_table"))
            return
        if self.links is None:
            # Asked for only when somebody wants to know. With many tables it can take a while, and then only a cursor that waited goes on.
            def spot():
                return self.pane, self.row, self.column, self.over, self.prompt
            before = spot()

            def then(answer):
                self.links = answer
                if spot() == before:
                    self.follow()
            self.ask(self.base.links, then)
            return
        found, here = self.connected(), self.names[self.column].casefold()
        direct = [one for one in found if one["out"] and here in [name.casefold() for name in one["own"]]]
        if len(direct) == 1:
            self.go(direct[0])
        elif not found:
            self.note = ("yellow", t("db_no_links"))
        else:
            self.over, self.menu, self.pick = "links", found, 0
            base = self.base

            def question():
                try:
                    return base.counts([(one["table"], one["equal"]) for one in found])
                except AgentError:
                    return []  # A large table without an index. The list works without numbers.

            def then(answer):
                for one, count in zip(found, answer):
                    one["count"] = count
            self.ask(question, then)

    def go(self, one):
        self.trail.append({name: getattr(self, name) for name in self.PLACE})
        self.load(one["table"], equal=one["equal"])

    def return_(self):
        self.cancel()
        for name, value in self.trail.pop().items():
            setattr(self, name, value)
        self.over, self.folds = "", (None, [])

    # ── Plan, file and earlier questions ─────────────────────────────
    def show_plan(self):
        base, sql, state = self.base, self.sql, (self.search, self.order, self.down)
        table, names, keys, equal = self.table, [one["name"] for one in self.meta], [one["name"] for one in self.meta if one["key"]], self.equal

        def then(answer):
            self.steps, self.over, self.scroll = answer, "plan", 0
        self.ask((lambda: base.steps(base.page_sql(table, names, *state, PAGE, 0, keys, equal))) if table else (lambda: base.plan(sql)), then)

    def free_name(self):
        name = re.sub(r"[^\w.-]+", "_", self.table["name"] if self.table else "query").strip("._") or "table"
        path, number = Path(f"{name[:80]}.csv"), 2
        while os.path.exists(path):
            path, number = Path(f"{name[:80]}-{number}.csv"), number + 1
        return str(path)

    def export(self, text):
        """Everything that the current view has, not only the rows that were loaded so far."""
        path = Path(os.path.expanduser(text))
        if text.endswith("/") or path.name in ("", "..") or os.path.isdir(path):
            self.note = ("yellow", t("db_no_name", single_line(text)))
            return
        if path.suffix.lower() not in (".csv", ".json"):
            path = path.with_name(path.name + ".csv")
        base, sql, table, state = self.base, self.sql, self.table, (self.search, self.order, self.down)
        names, keys, equal = [one["name"] for one in self.meta], [one["name"] for one in self.meta if one["key"]], self.equal
        number = self.number + 1

        def question():
            if os.path.lexists(path):
                raise AgentError(t("db_file_there", single_line(path)))
            found, rows = base.page(table, names, *state, MOST + 1, 0, keys, equal) if table else base.run(db.question(sql, base.source.kind), MOST + 1)
            if number != self.number:
                raise AgentError(t("db_stopped"))
            try:
                with open(os.open(path, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600), "w", encoding="utf-8", errors="replace", newline="") as stream:
                    try:
                        db.output(found or names, rows[:MOST], path.suffix.lower()[1:], stream)
                        stream.flush()
                    except BaseException:
                        path.unlink()  # Half of a file looks like a whole one.
                        raise
            except FileExistsError:
                raise AgentError(t("db_file_there", single_line(path))) from None
            except OSError as error:
                raise AgentError(t("db_no_write", single_line(path), single_line(error.strerror))) from None
            return len(rows)

        def then(count):
            self.note = ("yellow", t("db_saved_part", MOST, single_line(path))) if count > MOST else ("green", t("db_saved", count, single_line(path)))
        self.ask(question, then)

    def fit_columns(self):
        out = self.pointing()
        self.sizes, self.right = widths([("↗ " if name in out else "") + name for name in self.names], self.rows[:1000]), numbers(self.names, self.rows[:1000])
        self.column = min(self.column, max(len(self.names) - 1, 0))

    # ── Drawing ──────────────────────────────────────────────────────
    def view(self, w, h):
        name = ""
        if self.source:
            name = f"  {single_line(self.source.name, 40)} · {db.TITLES[self.source.kind]}"
            if not str(self.source.path).endswith(self.source.name) and self.source.name not in self.source.place():
                name += f" · {single_line(self.source.place(), 80)}"
        lines = [between(ink("accent", "  NOCTRA", True) + ink("fg_dim", "  󰆼" + (name or "  " + t("db_title"))), ink("green", "󰌾 " + t("db_read") + " "), w - 1)]
        lines.append(ink("muted", "─" * (w - 1)))
        room = max(h - 4, 1)
        lines += (self.browse(w - 1, room) if self.source else self.choice(w - 1, room))[:room]
        lines += [""] * (h - 2 - len(lines))
        lines.append(ink("muted", "─" * (w - 1)))
        lines.append(self.foot(w - 1))
        return lines[:h]

    def foot(self, w):
        if self.prompt:
            kind, text, place = self.prompt
            sign = {"sql": "SQL ❯ ", "rows": "󰍉 ", "tables": "󰍉 ", "file": "󰈔 "}[kind]
            room = max(w - width(sign) - 4, 5)
            begin = 0
            while width(text[begin:place]) > room - 1:
                begin += 1
            before, here, after = text[begin:place], text[place:place + 1] or " ", text[place + 1:]
            return "  " + ink("accent", sign, True) + ink("fg", before) + ink("bg", here, ground="accent") + ink("fg", cut(after, max(room - width(before) - 1, 0)))
        if self.busy and time.monotonic() - self.busy > 0.15:
            return "  " + ink("accent", SPIN[int(time.monotonic() * 10) % len(SPIN)]) + ink("fg_dim", " " + cut(t("db_loading"), w - 6))
        if self.note[1]:
            return "  " + ink(self.note[0], cut(self.note[1], w - 3))
        key = "db_keys_sources" if not self.source else self.KEYS[self.over] if self.over else "db_keys_tables" if self.pane == "tables" else "db_keys_rows"
        return "  " + ink("muted", cut(shorter(t(key), w - 3), w - 3))

    KEYS = {"row": "db_keys_over", "built": "db_keys_read", "plan": "db_keys_read", "keys": "db_keys_read", "links": "db_keys_links", "past": "db_keys_past"}

    def choice(self, w, h):
        lines = [""]
        first = max(0, min(self.spot - (h - 2) // 3, len(self.sources) - (h - 1) // 3))
        for i, one in enumerate(self.sources[first:], first):
            on = i == self.spot
            lines += [f"  {ink('accent', '▌') if on else ' '} " + ink("accent" if on else "fg", cut(f"󰆼 {single_line(one.name, 60)}", w - 26), on) + ink("muted", f"  {db.TITLES[one.kind]}"),
                      f"  {ink('accent', '▌') if on else ' '} " + ink("fg_dim" if on else "muted", cut("  " + single_line(one.place(), 300), w - 6)), ""]
        return lines

    def browse(self, w, h):
        if self.over:
            return self.overlay(w, h)
        if w < 70:
            return self.side(w, h) if self.pane == "tables" else self.grid(w, h)
        size = min(max([20, *(width(clean(one["name"], 60)) + 12 for one in self.tables)]), 34, w // 3)
        left, right = self.side(size, h), self.grid(w - size - 2, h)
        line = ink("muted", "│ ")
        return [pad(left[i] if i < len(left) else "", size) + line + (right[i] if i < len(right) else "") for i in range(h)]

    def pointing(self):
        """The columns that refer to another table."""
        return {one["name"] for one in self.meta if one["to"]}

    def side(self, w, h):
        found = self.visible()
        self.at = min(self.at, max(len(found) - 1, 0))
        lines = [" " + ink("fg_dim", cut(t("db_tables") + f" {len(found)}" + (f"  󰍉 {self.words}" if self.words else ""), w - 2), True)]
        first = max(0, min(self.at - (h - 1) // 2, len(found) - (h - 1)))
        for i, one in enumerate(found[first:first + h - 1], first):
            on, live = i == self.at, self.pane == "tables"
            count = "" if one["rows"] is None else short(one["rows"])
            text = cut(("󰈈 " if one["view"] else "󰓫 ") + clean(one["name"], 100), w - width(count) - 4)
            text += " " * max(w - 3 - width(text) - width(count), 1)
            ground = "bg_sel" if on and live else None
            opened = self.table is one
            lines.append(ink("accent", "▌" if on else " ") + ink("accent" if on or opened else "fg", text, on, ground) + ink("muted", count, ground=ground))
        return lines

    def grid(self, w, h):
        if not self.names:
            text = "" if self.busy else t("db_pick") if self.tables else ""
            return ["", " " + ink("muted", cut(text, w - 2))]
        title = clean(self.table["name"], 60) if self.table else "SQL  " + clean(self.sql, 200)
        # Where somebody came from. In a small window the last table is what counts.
        for one in reversed(self.trail):
            before = clean(one["table"]["name"], 30) + " › "
            if width(before + title) > w - 40:
                title = "… › " + title
                break
            title = before + title
        many = f"{self.row + 1 if self.rows else 0}/{len(self.rows)}{'+' if self.more else ''}"
        head = ink("fg", cut(title, w - 22), True) + (ink("yellow", f"  󰍉 {clean(self.search, 30)}") if self.search else "")
        if self.equal:
            left = w - 26 - width(head)
            head += ink("yellow", "  " + cut(clean(", ".join(f"{name} = {db.written(value)}" for name, value in self.equal), 80), left)) if left > 8 else ""
        lines = [between(head, ink("muted", many + " "), w)]
        room = h - 2
        self.top = max(min(self.top, self.row), self.row - room + 1, 0)
        # The chosen column is always in the picture.
        self.left = min(self.left, self.column)
        while self.left < self.column and sum(self.sizes[self.left:self.column + 1]) + 2 * (self.column - self.left) > w - 1:
            self.left += 1
        spots, used = [], 0
        for i in range(self.left, len(self.names)):
            if used >= w - 4:
                break
            size = min(self.sizes[i], w - 1 - used)
            spots.append((i, size))
            used += size + 2
        keys, out = {one["name"] for one in self.meta if one["key"]}, self.pointing()
        parts = []
        for i, size in spots:
            name = clean(self.names[i])
            sign = (" ↓" if self.down else " ↑") if self.names[i] == self.order else ""
            text = aligned(cut(("󰌆 " if self.names[i] in keys else "↗ " if self.names[i] in out else "") + name, size - width(sign)) + sign, size, self.right[i])
            parts.append(ink("accent" if i == self.column and self.pane == "rows" else "purple", text, True))
        lines.append("  ".join(parts))
        for i in range(self.top, min(self.top + room, len(self.rows))):
            on = i == self.row and self.pane == "rows"
            ground = "bg_sel" if on else None
            text = []
            for j, size in spots:
                value = self.rows[i][j] if j < len(self.rows[i]) else None
                here = on and j == self.column
                color = "bg" if here else "muted" if value is None or isinstance(value, bytes) else "cyan" if self.right[j] else "fg"
                text.append(ink(color, aligned(cell(value), size, self.right[j]), here, "accent" if here else ground))
            lines.append((ink("fg", "  ", ground=ground) if on else "  ").join(text))
        if not self.rows:
            lines.append(ink("muted", t("db_empty")))
        return lines

    def overlay(self, w, h):
        """One row with all of its values in full, how the table is built, a plan or a list to choose from."""
        if self.over in ("links", "past"):
            return self.choices(w, h)
        # A long value takes a moment to cut, so that happens once and not in every picture.
        state = (self.over, self.row, self.column, w, len(self.rows), self.number)
        if self.folds[0] != state:
            self.folds = (state, self.details(w))
        lines = self.folds[1]
        self.scroll = min(max(self.scroll, 0), max(len(lines) - h + 1, 0))
        title = clean(self.table["name"], 60) if self.table else "SQL"
        kind = {"row": f"{self.row + 1}/{len(self.rows)}", "built": t("db_built"), "plan": t("db_plan"), "keys": t("db_keys")}[self.over]
        return [" " + ink("fg", title, True) + ink("muted", "  " + kind), *lines[self.scroll:self.scroll + h - 1]]

    def details(self, w):
        lines = []
        if self.over == "row" and self.row < len(self.rows):
            size = min(max([width(clean(name)) for name in self.names] or [0]), 30)
            for i, name in enumerate(self.names):
                value = self.rows[self.row][i]
                text = db.written(value)
                if isinstance(value, str) and value[:1] in "{[" and len(value) < 200_000:
                    try:
                        text = json.dumps(json.loads(value), indent=2, ensure_ascii=False)
                    except (ValueError, RecursionError):
                        pass
                color = "muted" if value is None or isinstance(value, bytes) else "cyan" if self.right[i] else "fg"
                label = aligned(clean(name), size, True)
                for part in folded(text, w - size - 6):
                    lines.append("  " + ink("accent" if i == self.column else "purple", label, i == self.column) + "  " + ink(color, part))
                    label = " " * size
        elif self.over == "plan":
            columns, rows = self.steps
            bad = [db.slow(self.source.kind, columns, row) for row in rows]
            if len(columns) == 1:
                for row, whole in zip(rows, bad):
                    text = db.written(row[0])
                    lines += ["  " + ink("yellow" if whole else "fg", part) for part in folded(text, w - 4)]
            else:
                for i, (row, whole) in enumerate(zip(rows, bad)):
                    lines += [""] * bool(i) + ["  " + ink("purple", aligned(clean(name), 14, True)) + "  " + ink("yellow" if whole and name.lower() == "type" else "fg", cut(cell(value), w - 20))
                                               for name, value in zip(columns, row) if value is not None]
            if any(bad):
                lines += ["", "  " + ink("yellow", cut(t("db_plan_whole"), w - 3))]
        elif self.over == "keys":
            seen = dict.fromkeys(part for name in ("db_keys_rows", "db_more_keys", "db_keys_tables") for part in t(name).split(" · "))
            lines = ["  " + ink("accent", pad(one.partition(" ")[0], 8), True) + ink("fg", one.partition(" ")[2]) for one in seen]
        elif self.over == "built":
            rows = [[one["name"], one["type"], "" if one["null"] else "NOT NULL", one["default"] or "", one["to"] and "→ " + one["to"]] for one in self.meta]
            sizes = [min(max([0, *(width(clean(row[i])) for row in rows)]), limit) for i, limit in enumerate((34, 30, 8, 34, 40))]
            for one, row in zip(self.meta, rows):
                parts = [ink(color, aligned(clean(text), size, False), i == 0) for i, (text, size, color) in enumerate(zip(row, sizes, ("fg", "cyan", "muted", "fg_dim", "yellow")))]
                lines.append(look.fit("  " + ink("yellow", "󰌆 " if one["key"] else "  ") + "  ".join(parts), w))
        return lines

    def choices(self, w, h):
        linked = self.over == "links"
        many = len(self.menu)
        lines = [" " + ink("fg", cut(t("db_linked" if linked else "db_past"), w - 12), True) + ink("muted", f"  {many}")]
        if not many:
            return [*lines, "  " + ink("muted", cut(t("db_past_empty"), w - 3))]
        size = max(h - 1, 1)
        first = max(0, min(self.pick - size // 2, many - size))
        names = min(max([width(clean(one["table"]["name"], 40)) for one in self.menu]), w // 3) if linked else 0
        for i, one in enumerate(self.menu[first:first + size], first):
            on = i == self.pick
            ground = "bg_sel" if on else None
            if linked:
                text = pad(cut(clean(one["table"]["name"], 40), names), names)
                condition = clean(", ".join(f"{name} = {value.hex() if isinstance(value, bytes) else value}" for name, value in one["equal"]), 200)
                count = "" if one["count"] is None else f"{one['count']:,}".replace(",", " ")
                parts = [("yellow" if one["out"] else "cyan", "→ " if one["out"] else "← "), ("accent" if on else "fg", text + "  "), ("fg_dim", cut(condition, max(w - names - width(count) - 9, 0)))]
            else:
                count = ""
                parts = [("yellow", "★ " if one in self.past.kept else "  "), ("accent" if on else "fg", cut(clean(one, 500), w - 6))]
            used = sum(width(part) for _, part in parts)
            lines.append(ink("accent", "▌" if on else " ") + "".join(ink(color, part, on and color == "accent", ground) for color, part in parts)
                         + ink("muted", " " * max(w - 2 - used - width(count), 0) + count, ground=ground))
        return lines

    # ── Keys ─────────────────────────────────────────────────────────
    def typed(self, key):
        kind, text, place = self.prompt
        if key == "\x1b[200~":
            self.paste = True
        elif key == "\x1b[201~":
            self.paste = False
        elif self.paste:
            key = " " if key in "\r\n\t" else key
            if key.isprintable():
                text, place = text[:place] + key + text[place:], place + 1
        elif key in ("\x1b", "\x03"):
            self.prompt = None
            if kind == "tables":
                self.words = ""
            return
        elif key in ENTER:
            self.prompt = None
            if kind == "sql" and text.strip():
                self.history = [*(one for one in self.history if one != text), text][-db.MOST_PAST:]
                try:
                    db.question(text, self.source.kind)
                    self.past.add(text)
                except AgentError:
                    pass  # Not a question that reads. It could be anything, even a password in the wrong window.
                self.run_sql(text)
            elif kind == "file" and text.strip():
                self.export(text.strip())
            elif kind == "rows":
                self.load(search=text.strip())
            elif kind == "tables" and len(self.visible()) == 1:
                self.trail = []
                self.load(self.visible()[0])
            return
        elif key in BACK:
            text, place = text[:max(place - 1, 0)] + text[place:], max(place - 1, 0)
        elif key == "\x1b[3~":
            text = text[:place] + text[place + 1:]
        elif key == "\x15":
            text, place = text[place:], 0
        elif key == "\x17":
            begin = len(re.sub(r"\S+\s*$", "", text[:place]))
            text, place = text[:begin] + text[place:], begin
        elif key in LEFT:
            place = max(place - 1, 0)
        elif key in RIGHT:
            place = min(place + 1, len(text))
        elif key in ("\x1b[H", "\x1bOH", "\x1b[1~", "\x01"):
            place = 0
        elif key in ("\x1b[F", "\x1bOF", "\x1b[4~", "\x05"):
            place = len(text)
        elif kind == "sql" and self.history and key in (*UP, *DOWN):
            self.back = min(max(self.back + (1 if key in UP else -1), 0), len(self.history))
            text = self.history[-self.back] if self.back else ""
            place = len(text)
        elif len(key) == 1 and key.isprintable():
            text, place = text[:place] + key + text[place:], place + 1
        if kind == "tables":
            self.words, self.at = text, 0
        self.prompt = (kind, text, place)

    def key(self, key, h):
        """False ends the viewer."""
        if self.prompt and key == "\x12" and self.prompt[0] == "sql":
            self.prompt = None
        elif self.prompt:
            self.typed(key)
            return True
        if key in ("\x03", "q"):
            return False
        step = {**dict.fromkeys((*UP, "k"), -1), **dict.fromkeys((*DOWN, "j"), 1), "\x1b[5~": 5 - h, "\x1b[6~": h - 5,
                **dict.fromkeys(("\x1b[H", "\x1bOH", "\x1b[1~", "g"), -10**9), **dict.fromkeys(("\x1b[F", "\x1bOF", "\x1b[4~", "G"), 10**9)}.get(key)
        if not self.source:
            if step:
                self.spot = min(max(self.spot + step, 0), len(self.sources) - 1)
            elif key in (*ENTER, *RIGHT):
                self.open(self.sources[self.spot])
            return key != "\x1b"
        if key == "\x1b" and self.busy and self.base:
            self.cancel()
            self.note = ("yellow", t("db_stopped"))
        elif self.over in ("links", "past"):
            self.key_menu(key, step)
        elif self.over:
            if step:
                self.scroll = max(self.scroll + step, 0)
            elif key in LEFT or key in RIGHT:
                if self.over == "row":
                    self.row = min(max(self.row + (1 if key in RIGHT else -1), 0), len(self.rows) - 1)
            elif key == "y" and self.over == "row":
                self.copy()
            elif key in ("\x1b", "d", "x", "?", *ENTER, *BACK):
                self.over = ""
        elif not self.base:
            if key in ("\x1b", *LEFT, *BACK):
                if len(self.sources) < 2:
                    return False
                self.close()
        elif key == ":":
            self.prompt, self.back = ("sql", self.sql, len(self.sql)), 0
        elif key == "\x12":
            self.over, self.menu, self.pick = "past", self.past.all(), 0
        elif key == "?":
            self.over, self.scroll = "keys", 0
        elif key == "\t" and self.names:
            self.pane = "rows" if self.pane == "tables" else "tables"
        elif self.pane == "tables":
            return self.key_tables(key, step)
        else:
            self.key_rows(key, step)
        return True

    def key_menu(self, key, step):
        one = self.menu[self.pick] if self.menu else None
        if step:
            self.pick = min(max(self.pick + step, 0), max(len(self.menu) - 1, 0))
        elif key in ("\x1b", "f", "\x12", *LEFT, *BACK):
            self.over = ""
        elif one is None:
            pass
        elif self.over == "links":
            if key in (*ENTER, *RIGHT):
                self.over = ""
                self.go(one)
        elif key in ENTER:
            self.over = ""
            self.past.add(one)
            self.run_sql(one)
        elif key in RIGHT:
            self.over, self.prompt, self.back = "", ("sql", one, len(one)), 0
        elif key in ("*", "x"):
            self.past.keep(one) if key == "*" else self.past.drop(one)
            self.menu = self.past.all()
            self.pick = self.menu.index(one) if one in self.menu else min(self.pick, max(len(self.menu) - 1, 0))

    def key_tables(self, key, step):
        found = self.visible()
        if step:
            self.at = min(max(self.at + step, 0), max(len(found) - 1, 0))
        elif key in (*ENTER, *RIGHT) and found:
            if key in RIGHT and self.table is found[self.at] and self.names:
                self.pane = "rows"
            else:
                self.trail = []
                self.load(found[self.at])
        elif key == "/":
            self.prompt = ("tables", self.words, len(self.words))
        elif key == "r":
            self.open(self.source)
        elif key in ("\x1b", *BACK):
            if self.words:
                self.words = ""
            elif len(self.sources) < 2:
                return False
            else:
                self.close()
        return True

    def key_rows(self, key, step):
        if step:
            self.row = min(max(self.row + step, 0), max(len(self.rows) - 1, 0))
            if step > 0 and self.more and not self.busy and self.row >= len(self.rows) - 20:
                self.load(start=len(self.rows))
        elif key in LEFT or key == "h":
            if self.column:
                self.column -= 1
            else:
                self.pane = "tables"
        elif key in RIGHT or key == "l":
            self.column = min(self.column + 1, max(len(self.names) - 1, 0))
        elif key in ENTER and self.rows:
            self.over, self.scroll = "row", 0
        elif key == "d" and self.meta:
            self.over, self.scroll = "built", 0
        elif key == "y" and self.rows:
            self.copy()
        elif key == "f" and self.rows:
            self.follow()
        elif key == "x" and (self.table or self.sql):
            self.show_plan()
        elif key == "e" and self.names:
            name = self.free_name()
            self.prompt = ("file", name, len(name))
        elif key == "s" and self.table and self.names:
            # First up, then down, then as before.
            name = self.names[self.column]
            # Pressed twice, the second time counts from the first one, even if its rows are not here yet.
            order, down = self.wanted if self.busy else (self.order, self.down)
            order, down = (name, False) if order != name else (name, True) if not down else (None, False)
            self.load(order=order, down=down)
        elif key == "/" and self.table:
            self.prompt = ("rows", self.search, len(self.search))
        elif key == "r":
            self.load() if self.table else self.run_sql(self.sql)
        elif key in ("\x1b", *BACK):
            if self.search:
                self.load(search="")
            elif self.trail:
                self.return_()
            else:
                self.pane = "tables"

    def copy(self):
        value = self.rows[self.row][self.column]
        text = "" if value is None else value.hex() if isinstance(value, bytes) else value
        if not clipboard(text):
            if len(text) > 70_000:
                self.note = ("yellow", t("db_too_long"))
                return
            sys.stdout.write(f"\x1b]52;c;{base64.b64encode(text.encode('utf-8', 'replace')).decode()}\x07")
        self.note = ("green", t("db_copied", clean(self.names[self.column], 40)))

    # ── The screen ───────────────────────────────────────────────────
    def paint(self):
        w, h = os.get_terminal_size(sys.stdout.fileno())
        lines = self.view(max(w, 20), max(h, 6))[:h]
        if len(self.shown) != h or self.wide != w:
            self.shown, self.wide = [None] * h, w
            sys.stdout.write("\x1b[2J")
        out = [f"\x1b[{i + 1};1H{line}\x1b[0m\x1b[K" for i, line in enumerate(lines) if line != self.shown[i]]
        if out:
            sys.stdout.write("\x1b[?2026h" + "".join(out) + "\x1b[?2026l")
        sys.stdout.flush()
        self.shown = lines
        return h

    def run(self):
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
            sys.stdout.write("\x1b[?1049h\x1b[?25l\x1b[?7l\x1b[?2004h")
            while True:
                self.listen()
                h = self.paint()
                if select.select([stdin], [], [], 0.05 if self.busy else 0.4)[0]:
                    data = os.read(stdin, 4096)
                    if not data:
                        break
                    keys, rest = look.split_keys(rest + data.decode("utf-8", "ignore"))
                    # A lone Escape is a key here, not the beginning of an answer of the terminal.
                    if rest == "\x1b":
                        keys, rest = [*keys, rest], ""
                    for key in keys:
                        if not self.key(key, h):
                            return
        except KeyboardInterrupt:
            pass
        finally:
            if self.base:
                self.base.stop()
            sys.stdout.write("\x1b[?2026l\x1b[?2004l\x1b[0m\x1b[?7h\x1b[?25h\x1b[?1049l")
            sys.stdout.flush()
            termios.tcsetattr(stdin, termios.TCSADRAIN, before)


def short(count):
    for unit in ("", "k", "M", "G"):
        if count < 1000 or unit == "G":
            return f"{count:.0f}{unit}"
        count /= 1000


def clipboard(text):
    """The clipboard of this computer. Over SSH it would be the wrong one, there the terminal has to do it."""
    env = os.environ
    if env.get("SSH_CONNECTION"):
        return False
    for wanted, *command in ((sys.platform == "darwin", "pbcopy"), (env.get("WSL_DISTRO_NAME"), "clip.exe"), (env.get("WAYLAND_DISPLAY"), "wl-copy"),
                             (env.get("DISPLAY"), "xclip", "-selection", "clipboard"), (env.get("DISPLAY"), "xsel", "-ib")):
        if wanted and shutil.which(command[0]):
            data = text.encode("utf-16" if command[0] == "clip.exe" else "utf-8", "replace")
            try:
                # pbcopy reads in the language of the environment, and that may be one without umlauts.
                if not subprocess.run(command, input=data, env={**env, "LC_ALL": "en_US.UTF-8"} if command[0] == "pbcopy" else None, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=3).returncode:
                    return True
            except (OSError, subprocess.SubprocessError):
                pass
    return False


def folded(text, size):
    """A long value in several lines, without anything that a terminal would obey."""
    lines = []
    for line in (text[:200_000] + "…" * (len(text) > 200_000)).replace("\r\n", "\n").replace("\t", "    ").split("\n"):
        indent = len(line) - len(line.lstrip(" "))
        line = " " * min(indent, 60) + clean(line, 200_000)
        begin = used = 0
        for place, sign in enumerate(line):
            wide = 1 if sign.isascii() else width(sign)
            if used + wide > max(size, 8):
                lines.append(line[begin:place])
                begin, used = place, 0
            used += wide
        lines.append(line[begin:])
        if len(lines) > 5000:
            break
    return lines


def start(sources, source):
    View(sources, source).run()
    return 0
