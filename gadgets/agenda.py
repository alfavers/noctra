"""Appointments from calendar files (iCalendar, RFC 5545). Standard library only.

Every calendar is untrusted text: a broken event is left out, and a file that takes too long to work out counts as not readable.
Repeated events: daily, weekly, monthly and yearly with the usual rules. Anything else (hourly, BYWEEKNO, BYYEARDAY) shows the first date only.
A change of one date and all that follow it (RANGE=THISANDFUTURE) changes this one date only.
"""
import bisect
import calendar
import datetime
import re
import time

DAY = datetime.timedelta(1)
WEEKDAYS = ("MO", "TU", "WE", "TH", "FR", "SA", "SU")
LINE = re.compile(r'([A-Za-z0-9-]+)((?:;[^:;="]+=(?:"[^"]*"|[^":;])*)*):(.*)', re.S)


# Names of Windows for calendars that use them without a description.
WINDOWS = {"W. Europe Standard Time": "Europe/Berlin", "Romance Standard Time": "Europe/Paris", "Central Europe Standard Time": "Europe/Budapest",
           "Central European Standard Time": "Europe/Warsaw", "GMT Standard Time": "Europe/London", "Greenwich Standard Time": "Atlantic/Reykjavik",
           "E. Europe Standard Time": "Europe/Chisinau", "FLE Standard Time": "Europe/Helsinki", "GTB Standard Time": "Europe/Bucharest",
           "Turkey Standard Time": "Europe/Istanbul", "Russian Standard Time": "Europe/Moscow", "Iran Standard Time": "Asia/Tehran",
           "Arabian Standard Time": "Asia/Dubai", "Israel Standard Time": "Asia/Jerusalem", "India Standard Time": "Asia/Kolkata",
           "China Standard Time": "Asia/Shanghai", "Singapore Standard Time": "Asia/Singapore", "Tokyo Standard Time": "Asia/Tokyo",
           "Korea Standard Time": "Asia/Seoul", "AUS Eastern Standard Time": "Australia/Sydney", "New Zealand Standard Time": "Pacific/Auckland",
           "E. South America Standard Time": "America/Sao_Paulo", "Atlantic Standard Time": "America/Halifax", "Eastern Standard Time": "America/New_York",
           "Central Standard Time": "America/Chicago", "Mountain Standard Time": "America/Denver", "US Mountain Standard Time": "America/Phoenix",
           "Pacific Standard Time": "America/Los_Angeles", "Alaskan Standard Time": "America/Anchorage", "Hawaiian Standard Time": "Pacific/Honolulu"}


class TooSlow(ValueError):
    pass


# ── Reading ──────────────────────────────────────────────────────────
def parts(text):
    """All components as (name, {property: [(parameters, value)]}, [children]), without the outer VCALENDAR."""
    root = ("", {}, [])
    stack = [root]
    for line in re.sub(r"\r?\n[ \t]", "", text).splitlines():
        match = LINE.match(line)
        if not match:
            continue
        name, parameters, value = match[1].upper(), match[2], match[3]
        if name == "BEGIN":
            if len(stack) > 8:
                raise ValueError("nested too deep")
            child = (value.strip().upper(), {}, [])
            stack[-1][2].append(child)
            stack.append(child)
        elif name == "END":
            if len(stack) > 1:
                stack.pop()
        else:
            found = {key.upper(): quoted or simple for key, quoted, simple in re.findall(r';([^:;="]+)=(?:"([^"]*)"|([^":;]*))', parameters)}
            stack[-1][1].setdefault(name, []).append((found, value))
    return root[2]


def plain(value):
    return re.sub(r"\\(.)", lambda m: " " if m[1] in "nN" else m[1], value, flags=re.S)


def moment(value):
    """(date and time without a zone, only a day?, UTC?)"""
    match = re.fullmatch(r"(\d{4})(\d\d)(\d\d)(?:T(\d\d)(\d\d)(\d\d)?(Z)?)?", value.strip())
    if not match:
        raise ValueError("no date")
    year, month, day, hour, minute, second = (int(part or 0) for part in match.groups()[:6])
    return datetime.datetime(year, month, day, hour, minute, min(second, 59)), match[4] is None, match[7] is not None


def length(value):
    match = re.fullmatch(r"\+?P(?:(\d{1,4})W)?(?:(\d{1,5})D)?(?:T(?:(\d{1,6})H)?(?:(\d{1,7})M)?(?:(\d{1,8})S)?)?", value.strip())
    if not match:
        raise ValueError("no duration")
    weeks, days, hours, minutes, seconds = (int(part or 0) for part in match.groups())
    return datetime.timedelta(weeks * 7 + days, hours * 3600 + minutes * 60 + seconds)


# ── Repeating ────────────────────────────────────────────────────────
def rule_of(value):
    rule = dict(part.upper().split("=", 1) for part in value.strip().split(";") if "=" in part)
    numbers = lambda key: [int(n) for n in rule[key].split(",")] if rule.get(key) else []  # noqa: E731
    days = []
    for part in rule.get("BYDAY", "").split(","):
        match = re.fullmatch(r"([+-]?\d{1,2})?(MO|TU|WE|TH|FR|SA|SU)", part.strip())
        if match:
            days.append((int(match[1] or 0), WEEKDAYS.index(match[2])))
    known = rule.get("FREQ") in ("DAILY", "WEEKLY", "MONTHLY", "YEARLY") and not {"BYWEEKNO", "BYYEARDAY", "BYHOUR", "BYMINUTE", "BYSECOND"} & rule.keys()
    return {"freq": rule["FREQ"] if known else "", "interval": max(int(rule.get("INTERVAL", 1)), 1), "count": int(rule["COUNT"]) if "COUNT" in rule else None,
            "until": rule.get("UNTIL"), "days": days, "monthdays": numbers("BYMONTHDAY"), "months": numbers("BYMONTH"),
            "place": numbers("BYSETPOS"), "first": WEEKDAYS.index(rule["WKST"]) if rule.get("WKST") in WEEKDAYS else 0}


def _in_span(first, last, days):
    """Days of this span that match, for example the last Friday (-1, 4)."""
    found = set()
    for place, weekday in days:
        all_ = [first + DAY * n for n in range((weekday - first.weekday()) % 7, (last - first).days + 1, 7)]
        if not place:
            found.update(all_)
        elif abs(place) <= len(all_):
            found.add(all_[place - 1 if place > 0 else place])
    return found


def _month(year, month, rule, day):
    last = calendar.monthrange(year, month)[1]
    first = datetime.date(year, month, 1)
    chosen = {n if n > 0 else last + 1 + n for n in rule["monthdays"]}
    by_number = {first + DAY * (n - 1) for n in chosen if 1 <= n <= last}
    if rule["days"]:
        found = _in_span(first, first + DAY * (last - 1), rule["days"])
        return found & by_number if rule["monthdays"] else found
    if rule["monthdays"]:
        return by_number
    return {first + DAY * (day - 1)} if day <= last else set()


def _periods(start, rule, low):
    """First day of each period with the matching days in it. Without a number of repetitions it starts shortly before the wanted time."""
    begin, step, freq = start.date(), rule["interval"], rule["freq"]
    skip = lambda size: 0 if rule["count"] is not None or low <= start else max((low - start).days // size // step - 1, 0)  # noqa: E731
    fits = lambda day: (not rule["months"] or day.month in rule["months"])  # noqa: E731
    if freq == "DAILY":
        n = skip(1)
        while True:
            day = begin + DAY * (n * step)
            last = calendar.monthrange(day.year, day.month)[1]
            good = fits(day) and (not rule["days"] or day.weekday() in [d for _, d in rule["days"]])
            good = good and (not rule["monthdays"] or day.day in rule["monthdays"] or day.day - last - 1 in rule["monthdays"])
            yield day, {day} if good else set()
            n += 1
    elif freq == "WEEKLY":
        week, n = begin - DAY * ((begin.weekday() - rule["first"]) % 7), skip(7)
        wanted = [d for _, d in rule["days"]] or [begin.weekday()]
        while True:
            monday = week + DAY * (7 * n * step)
            yield monday, {day for day in (monday + DAY * i for i in range(7)) if day.weekday() in wanted and fits(day)}
            n += 1
    elif freq == "MONTHLY":
        n = skip(31)
        while True:
            year, month = divmod(begin.year * 12 + begin.month - 1 + n * step, 12)
            first = datetime.date(year, month + 1, 1)
            yield first, _month(year, month + 1, rule, begin.day) if fits(first) else set()
            n += 1
    else:
        n = skip(366)
        while True:
            year = begin.year + n * step
            first = datetime.date(year, 1, 1)
            if rule["months"]:
                found = set().union(*(_month(year, month, rule, begin.day) for month in rule["months"] if 1 <= month <= 12))
            elif rule["monthdays"]:
                found = set().union(*(_month(year, month, {**rule, "days": []}, begin.day) for month in range(1, 13)))
                if rule["days"]:
                    found &= _in_span(first, datetime.date(year, 12, 31), rule["days"])
            elif rule["days"]:
                found = _in_span(first, datetime.date(year, 12, 31), rule["days"])
            else:
                found = _month(year, begin.month, rule, begin.day)
            yield first, found
            n += 1


def repeat(start, rule, low, high, until=None, end=None):
    """All times from low to high. Everything without a zone, as on the clock on the wall."""
    if not rule or not rule["freq"]:
        return [start] if low <= start <= high else []
    result, count = [], 0
    try:
        for first, days in _periods(start, rule, low):
            if end is not None and time.monotonic() > end:
                raise TooSlow
            if first > high.date() or until and first > until.date():
                break
            days = sorted(days)
            if rule["place"]:
                days = sorted({days[n - 1 if n > 0 else n] for n in rule["place"] if n and abs(n) <= len(days)})
            for day in days:
                when = datetime.datetime.combine(day, start.time())
                if when < start:
                    continue
                count += 1
                if rule["count"] is not None and count > rule["count"] or until and when > until or when > high:
                    return result
                if when >= low:
                    result.append(when)
    except (OverflowError, calendar.IllegalMonthError):
        pass  # The end of the calendar.
    return result


# ── Zones ────────────────────────────────────────────────────────────
class OwnZone(datetime.tzinfo):
    """A zone the calendar describes itself. Outlook uses names nobody else knows, such as "W. Europe Standard Time"."""

    def __init__(self, children, end):
        self.rules, self.years, self.end = [], {}, end
        for name, props, _ in children:
            if name not in ("STANDARD", "DAYLIGHT"):
                continue
            offsets = []
            for key in ("TZOFFSETFROM", "TZOFFSETTO"):
                sign, hours, minutes = re.fullmatch(r"([+-])(\d\d)(\d\d)(?:\d\d)?", props[key][0][1].strip()).groups()
                offsets.append(datetime.timedelta(minutes=(int(hours) * 60 + int(minutes)) * (-1 if sign == "-" else 1)))
            if abs(offsets[1]) >= DAY:
                raise ValueError("no offset")
            rule = rule_of(props["RRULE"][0][1]) if "RRULE" in props else None
            more = [moment(value)[0] for _, values in props.get("RDATE", []) for value in values.split(",")]
            until = moment(rule["until"])[0] if rule and rule["until"] else None
            self.rules.append((moment(props["DTSTART"][0][1])[0], rule, until, more, *offsets))
        if not self.rules:
            raise ValueError("no rules")

    def utcoffset(self, when):
        when = when.replace(tzinfo=None)
        if when.year not in self.years:
            low, high = datetime.datetime(max(when.year - 1, 1), 1, 1), datetime.datetime(when.year, 12, 31, 23, 59)
            changes = []
            if time.monotonic() > self.end:
                raise TooSlow
            for start, rule, until, more, _, to in self.rules:
                # One that changed long ago for the last time still counts.
                found = repeat(start, rule, low, high, until, self.end) + [day for day in more if day <= high]
                changes += [(day, to) for day in found or [start] if day <= high]
            changes.sort(key=lambda change: change[0])
            self.years[when.year] = [day for day, _ in changes], [to for _, to in changes]
        days, offsets = self.years[when.year]
        place = bisect.bisect_right(days, when)
        return offsets[place - 1] if place else min(self.rules, key=lambda rule: rule[0])[4]

    def dst(self, when):
        return datetime.timedelta(0)

    def tzname(self, when):
        return None


def zone_of(name, own):
    try:
        from zoneinfo import ZoneInfo
    except ImportError:
        return own.get(name)
    # Some programs put their own path in front: /mozilla.org/20070129_1/Europe/Berlin
    for candidate in (name, "/".join(name.split("/")[-2:])):
        try:
            return ZoneInfo(candidate)
        except (ValueError, OSError, KeyError):
            continue
    if name not in own and name in WINDOWS:
        return zone_of(WINDOWS[name], own)
    return own.get(name)


def stamp(when, zone):
    return when.replace(tzinfo=zone).timestamp() if zone else when.timestamp()


# ── Events ───────────────────────────────────────────────────────────
def events(text, low, high, seconds=10):
    """[start, end, whole day?, title, place] for everything between the two times (seconds since 1970)."""
    end = time.monotonic() + seconds
    every = [part for outer in parts(text) for part in (outer[2] if outer[0] == "VCALENDAR" else [outer])]
    own = {}
    for name, props, children in every:
        if name == "VTIMEZONE":
            try:
                own[props["TZID"][0][1].strip()] = OwnZone(children, end)
            except (KeyError, ValueError, AttributeError, OverflowError):
                continue
    result, moved = [], set()
    # An event that was moved replaces its place in the series.
    for name, props, _ in every:
        if name == "VEVENT" and "RECURRENCE-ID" in props:
            if time.monotonic() > end:
                raise TooSlow
            try:
                moved.add((props["UID"][0][1], _time(props["RECURRENCE-ID"][0], own)[0]))
            except TooSlow:
                raise
            except (KeyError, ValueError, OverflowError, OSError):
                continue
    for name, props, _ in every:
        if name == "VEVENT":
            if time.monotonic() > end:
                raise TooSlow
            try:
                result += _event(props, own, moved, low, high, end)
            except TooSlow:
                raise
            except (KeyError, ValueError, IndexError, OverflowError, OSError, TypeError):
                continue
    return sorted(result, key=lambda event: (event[0], not event[2], event[3]))


def _time(entry, own):
    """(seconds since 1970, as on the wall, zone, only a day?)"""
    parameters, value = entry
    wall, day, utc = moment(value)
    zone = datetime.timezone.utc if utc else zone_of(parameters["TZID"], own) if parameters.get("TZID") and not day else None
    return stamp(wall, zone), wall, zone, day


def _event(props, own, moved, low, high, end):
    if any(value.strip().upper() == "CANCELLED" for _, value in props.get("STATUS", [])):
        return []
    begin, wall, zone, day = _time(props["DTSTART"][0], own)
    clock = False
    if "DTEND" in props:
        last = _time(props["DTEND"][0], own)
        # In the same zone the clock on the wall counts, also in the night when it is changed.
        clock = last[2] is zone or last[2] == zone
        lasts = last[1] - wall if day or clock else datetime.timedelta(seconds=last[0] - begin)
    elif "DURATION" in props:
        lasts = length(props["DURATION"][0][1])
    else:
        lasts = DAY if day else datetime.timedelta(0)
    lasts = max(lasts, DAY if day else datetime.timedelta(0))
    title, place = (plain(props[key][0][1]) if key in props else "" for key in ("SUMMARY", "LOCATION"))
    # On the wall anywhere in the world, so a day more on both sides.
    first, final = datetime.datetime.fromtimestamp(low) - lasts - 2 * DAY, datetime.datetime.fromtimestamp(high) + 2 * DAY
    times = []
    if "RECURRENCE-ID" in props or "RRULE" not in props:
        times.append(wall)
    else:
        for _, value in props["RRULE"]:
            rule, until = rule_of(value), None
            if rule["until"]:
                until, only, utc = moment(rule["until"])
                if utc and not day:
                    at = until.replace(tzinfo=datetime.timezone.utc).timestamp()
                    until = datetime.datetime.fromtimestamp(at) if zone is None else until + zone.utcoffset(until.replace(tzinfo=zone))
                elif only:
                    until += DAY - datetime.timedelta(seconds=1)
            times += repeat(wall, rule, first, final, until, end)
    if "RECURRENCE-ID" not in props:
        for parameters, values in props.get("RDATE", []):
            for value in values.split(",")[:1000]:
                if time.monotonic() > end:
                    raise TooSlow
                times.append(_time((parameters, value.split("/")[0]), own)[1])
    out, free = set(), set()
    for parameters, values in props.get("EXDATE", []):
        for value in values.split(","):
            if time.monotonic() > end:
                raise TooSlow
            at, on, _, whole = _time((parameters, value), own)
            if whole and not day:
                free.add(on.date())
            out.add(at)
    uid = props["UID"][0][1] if "UID" in props else None
    result = []
    for when in sorted(set(times)):
        at = stamp(when, zone)
        if at in out or when.date() in free or "RECURRENCE-ID" not in props and (uid, at) in moved:
            continue
        stop = stamp(when + lasts, None if day else zone) if day or clock else at + lasts.total_seconds()
        if at < high and (stop > low or at == stop >= low):
            result.append([at, stop, day, title, place])
    return result
