"""Are my websites up, is my CI green? Only what the user has named in status.txt is asked: websites directly, GitHub through gh.

A line of the file is an address or owner/repository, a tab and a name. An address may hold a secret, so the file is
only for the user, and nothing but the name and the host is shown.
"""
import errno
import hashlib
import http.client
import ipaddress
import json
import re
import socket
import ssl
import threading
import time
import urllib.error
import urllib.parse
import urllib.request

import sensors
from sensors import clean

FILE = sensors.CONFIG / "status.txt"
MOST = 20
SECONDS = 25
PAUSE = 3
REPOSITORY = re.compile(r"[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})/[\w.-]{1,100}", re.A)
# The server is there, it only does not want to talk to a program or without a password.
ALIVE = (401, 403, 405, 429)
QUERY = ("query($o:String!,$r:String!){repository(owner:$o,name:$r){defaultBranchRef{target{... on Commit"
         "{statusCheckRollup{state}}}}}}")


def entries():
    """[id, target, name] of everything that is watched."""
    result = []
    for line in sensors.read(FILE, "").splitlines():
        target, _, name = line.partition("\t")
        # The file may have been written by hand.
        target = understand(target)
        if target and target not in [row[1] for row in result]:
            result.append([hashlib.sha256(target.encode()).hexdigest()[:12], target, clean(name, 40) or shown(target)])
    return result[:MOST]


def entries_write(rows):
    sensors.write(FILE, "".join(f"{target}\t{name}\n" for _, target, name in rows))


def is_site(target):
    return target.startswith(("https://", "http://"))


def shown(target):
    """Without what could be a secret."""
    return clean(urllib.parse.urlsplit(target).hostname or "" if is_site(target) else target, 60)


def understand(text):
    """What the user typed as an address or owner/repository, or None."""
    text = text.strip()
    found = re.fullmatch(r"(?:https?://)?(?:www\.)?github\.com/([^/?#]+/[^/?#]+?)(?:\.git)?/?", text, re.I)
    text = found[1] if found else text
    if REPOSITORY.fullmatch(text):
        return text
    if not re.match(r"https?://", text, re.I):
        if "://" in text:
            return None
        text = ("http://" if re.match(r"(localhost|127\.0\.0\.1|\[::1\])(?![\w.-])", text) else "https://") + text
    try:
        part = urllib.parse.urlsplit(text)
        # A password in the address would travel in a way that nobody expects.
        if not part.hostname or "@" in part.netloc or re.search(r"[\s\x00-\x1f\x7f]", text) or part.port == 0:
            return None
        part.hostname.encode("idna")
    except (ValueError, UnicodeError):
        return None
    return text if "." in part.hostname or ":" in part.hostname or part.hostname == "localhost" or part.port else None


def is_public(target):
    """On the internet, as far as the address tells."""
    if not is_site(target):
        return True
    host = urllib.parse.urlsplit(target).hostname or ""
    try:
        return ipaddress.ip_address(host).is_global
    except ValueError:
        return "." in host and not host.endswith((".local", ".lan", ".internal", ".home.arpa", ".fritz.box", ".localhost"))


# ── Websites ─────────────────────────────────────────────────────────
class _Web(urllib.request.HTTPRedirectHandler, urllib.request.HTTPSHandler):
    """Follows only to other websites and remembers the certificate of the first one."""

    def __init__(self):
        urllib.request.HTTPSHandler.__init__(self)
        self.expires = None

    def redirect_request(self, request, file, code, message, headers, address):
        if not address.lower().startswith(("https://", "http://")):
            raise OSError("leads away from the web")
        return super().redirect_request(request, file, code, message, headers, address)

    def https_open(self, request):
        web = self

        class Connection(http.client.HTTPSConnection):
            def connect(self):
                super().connect()
                if web.expires is None:
                    web.expires = ssl.cert_time_to_seconds((self.sock.getpeercert() or {}).get("notAfter", "Jan  1 00:00:00 2100 GMT"))
        return self.do_open(Connection, request, context=sensors.trusted())


def _plain(address):
    """Letters of other languages in the way the web wants them."""
    part = urllib.parse.urlsplit(address)
    host = part.hostname if ":" in part.hostname else part.hostname.encode("idna").decode()
    host = f"[{host}]" if ":" in host else host
    return urllib.parse.urlunsplit((part.scheme, host + (f":{part.port}" if part.port else ""), urllib.parse.quote(part.path, "/%:@!$&'()*+,;=~"),
                                    urllib.parse.quote(part.query, "/%:@!$&'()*+,;=~?"), ""))


def site(address, seconds=8):
    """{"state": ok, bad or offline, "why": a word, "ms": ..., "days": until the certificate ends, "heard": somebody answered}"""
    web, begin = _Web(), time.monotonic()
    result = {"state": "bad", "why": "down"}
    try:
        with urllib.request.build_opener(web).open(urllib.request.Request(_plain(address), headers={"User-Agent": "noctra"}), timeout=seconds) as answer:
            result = {"state": "ok", "why": str(answer.status)}
    except urllib.error.HTTPError as error:
        result = {"state": "ok" if error.code in ALIVE else "bad", "why": str(error.code)}
        error.close()
    except (OSError, ValueError, http.client.HTTPException) as error:
        reason = getattr(error, "reason", error)
        if isinstance(reason, ssl.SSLCertVerificationError):
            result.update(why="tls", heard=True)
        elif isinstance(reason, (ConnectionRefusedError, ConnectionResetError, http.client.HTTPException)):
            # Somebody at the other end has said no, so there is a connection.
            result["heard"] = True
        elif isinstance(reason, socket.gaierror) or getattr(reason, "errno", 0) in (errno.ENETUNREACH, errno.ENETDOWN, errno.EHOSTUNREACH):
            result = {"state": "offline", "why": "offline"}
    result["ms"] = round((time.monotonic() - begin) * 1000)
    if web.expires:
        result["days"] = int((web.expires - time.time()) // 86400)
    return result


def _site_twice(address):
    """One lost answer is no failure."""
    first = site(address)
    if first["state"] == "ok":
        return first
    time.sleep(PAUSE)
    return site(address)


# ── GitHub ───────────────────────────────────────────────────────────
def repository(name):
    """The CI of the newest commit in the main branch, also one that runs elsewhere and only reports to GitHub."""
    owner, _, repo = name.partition("/")
    text = sensors.run("gh", "api", "graphql", "-f", f"o={owner}", "-f", f"r={repo}", "-f", f"query={QUERY}", timeout=15)
    try:
        rollup = json.loads(text or "")["data"]["repository"]["defaultBranchRef"]["target"]["statusCheckRollup"]
        state = rollup["state"] if rollup else ""
    except (ValueError, KeyError, TypeError):
        return {"state": "unknown", "why": "ci_unknown"}
    state = {"SUCCESS": "ok", "FAILURE": "bad", "ERROR": "bad", "PENDING": "wait", "EXPECTED": "wait"}.get(state, "none")
    return {"state": state, "why": f"ci_{state}"}


ASKING = {}


# ── All together ─────────────────────────────────────────────────────
def check(rows=None, tell=None):
    """The state of everything, by id. tell(name, fine) hears of what has changed since the last time."""
    rows = entries() if rows is None else rows
    if not rows:
        return None
    found, end = {}, time.monotonic() + SECONDS
    old = sensors.load(sensors.CACHE / "status.json", {}).get("value")
    old = old if isinstance(old, dict) else {}

    def ask(key, target):
        found[key] = _site_twice(target) if is_site(target) else repository(target)

    for key, target, _ in rows:
        # A server that never comes to an end keeps one thread busy, not a new one each time.
        if key not in ASKING or not ASKING[key].is_alive():
            ASKING[key] = threading.Thread(target=ask, args=(key, target), daemon=True)
            ASKING[key].start()
    for key, _, _ in rows:
        ASKING[key].join(max(end - time.monotonic(), 0))
    now = {key: dict(found.get(key) or {"state": "bad" if is_site(target) else "unknown", "why": "down" if is_site(target) else "ci_unknown"})
           for key, target, _ in rows}
    public = [now[key] for key, target, _ in rows if is_public(target)]
    silent = [one for one in public if one["why"] in ("down", "offline", "ci_unknown") and not one.get("heard")]
    if len(silent) < len(public):
        # Others on the internet answer, so it is not the connection of this computer.
        for one in silent:
            if one["state"] == "offline":
                one.update(state="bad", why="down")
    elif sum(one["why"] != "ci_unknown" for one in silent) > 1:
        # All of them at the same moment: that is the connection, unless it goes on like this.
        for key, one in now.items():
            before = old.get(key)
            times = before.get("silent", 0) if isinstance(before, dict) else 0
            if any(one is other for other in silent) and one["state"] == "bad" and isinstance(times, int):
                one["silent"] = times + 1
                if times < 2:
                    one.update(state="offline", why="offline")
    for key, _, name in rows:
        before = old.get(key)
        last = before.get("last") if isinstance(before, dict) else None
        one = now[key]
        one["name"] = name
        # Waiting and unknown are no news: what counts is the last clear answer.
        one["last"] = one["state"] if one["state"] in ("ok", "bad") else last
        if tell and last in ("ok", "bad") and one["last"] != last:
            tell(name, one["last"] == "ok")
    return now
