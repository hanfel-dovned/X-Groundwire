#!/usr/bin/env python3
"""Static mock of the %x agent's HTTP surface, so desk/app/x/ can be opened without a ship.

    python3 tools/ui-mock/server.py [--port 8099] [--sample state.json] [--guest]

Then open http://127.0.0.1:8099/apps/x .  Switch samples at run time with
http://127.0.0.1:8099/mock/use/<name>  (state, empty, trouble, hostile).

It serves the page, app.js and style.css from desk/app/x with the response headers of
CONTRACT 4.5 (including the content-security-policy), answers GET /apps/x/api/state from a
JSON sample file, and applies the POST checks of CONTRACT 4.5 in the contract's order
(auth, csrf, content-type, size, body).  POSTs change the in-memory sample in a rough,
plausible way; this is NOT the agent's logic and proves nothing about it.
Standard library only; binds 127.0.0.1 only; makes no outbound request.
"""
import argparse
import copy
import json
import os
import re
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.normpath(os.path.join(HERE, "..", "..", "desk", "app", "x"))
SAMPLES = {"state": "state.json", "empty": "state-empty.json",
           "trouble": "state-trouble.json", "hostile": "state-hostile.json"}
MAX_ID = 2 ** 63 - 1
CSP = ("default-src 'none'; script-src 'self'; style-src 'self'; connect-src 'self'; "
       "img-src 'self' data:; base-uri 'none'; form-action 'none'")
STATIC = {"/apps/x": ("index.html", "text/html; charset=utf-8"),
          "/apps/x/": ("index.html", "text/html; charset=utf-8"),
          "/apps/x/app.js": ("app.js", "text/javascript; charset=utf-8"),
          "/apps/x/style.css": ("style.css", "text/css; charset=utf-8")}
SHIP_POSTS = ("recheck", "accept", "forget", "block", "unblock")

STATE = {}
GUEST = False


def load_sample(name):
    with open(os.path.join(HERE, name), encoding="utf-8") as f:
        s = json.load(f)
    shift = int(time.time()) - s["now"]          # keep the sample's relative times
    def bump(o):
        for k in ("now", "first", "checked", "due", "until", "at"):
            if isinstance(o.get(k), int):
                o[k] += shift
    bump(s)
    if isinstance(s.get("halt"), int):
        s["halt"] += shift
    for key in ("ids", "cold", "adds"):
        for o in s[key]:
            bump(o)
    STATE.clear()
    STATE.update(s)


def parse_id(t):
    if not isinstance(t, str) or not re.fullmatch(r"[1-9][0-9]{0,18}", t):
        return None
    return t if int(t) <= MAX_ID else None


def find(ship):
    for i in STATE["ids"]:
        if i["ship"] == ship:
            return i
    return None


def apply(path, body):
    """Return an error tag, or None."""
    now = int(time.time())
    if path == "add":
        if not isinstance(body, dict) or not isinstance(body.get("accept", False), bool):
            return "bad-json"
        tip = parse_id(body.get("tip"))
        if tip is None:
            return "bad-id"
        STATE["adds"].insert(0, {"tip": tip, "at": now, "state": "pending", "ship": None, "why": None})
        del STATE["adds"][32:]
        return None
    if path in SHIP_POSTS:
        if not isinstance(body, dict):
            return "bad-json"
        ship = body.get("ship")
        if not isinstance(ship, str) or not re.fullmatch(r"~[a-z]{3,6}(-[a-z]{6}|--[a-z]{6})*", ship):
            return "bad-ship"
        rec = find(ship)
        if path == "recheck" and rec:
            rec["checked"] = now
            rec["source"] = "manual"
            rec["why"] = None
        elif path == "accept" and rec and rec["loose"]:
            rec["loose"], rec["accepted"] = False, True
        elif path in ("forget", "block") and rec:
            rec["status"] = "forgot"
        if path == "block" and ship not in STATE["block"]:
            STATE["block"].append(ship)
        if path == "unblock" and ship in STATE["block"]:
            STATE["block"].remove(ship)
        return None
    if path == "config":
        if not isinstance(body, dict):
            return "bad-json"
        r, s = body.get("refresh"), body.get("strict")
        if r is None and s is None:
            return "bad-json"
        if r is not None and (isinstance(r, bool) or not isinstance(r, int) or r < 0):
            return "bad-json"
        if s is not None and not isinstance(s, bool):
            return "bad-json"
        if r is not None:
            STATE["refresh"] = max(3600, min(7 * 86400, r))
        if s is not None:
            STATE["strict"] = s
        return None
    return "not-found"


class H(BaseHTTPRequestHandler):
    server_version = "xgw-ui-mock"

    def out(self, code, ctype, data, page=False, extra=()):
        self.send_response(code)
        self.send_header("content-type", ctype)
        self.send_header("content-length", str(len(data)))
        self.send_header("cache-control", "no-store")
        self.send_header("x-content-type-options", "nosniff")
        self.send_header("referrer-policy", "no-referrer")
        if page:
            self.send_header("content-security-policy", CSP)
        for k, v in extra:
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(data)

    def js(self, code, obj):
        self.out(code, "application/json", json.dumps(obj, ensure_ascii=False).encode("utf-8"))

    def err(self, code, tag):
        self.js(code, {"ok": False, "err": tag})

    def do_GET(self):
        path = self.path.split("?", 1)[0]
        if path.startswith("/mock/use/"):
            name = path[len("/mock/use/"):]
            if name not in SAMPLES:
                return self.err(404, "not-found")
            load_sample(SAMPLES[name])
            return self.out(307, "text/plain", b"", extra=(("location", "/apps/x"),))
        if path in STATIC:
            if GUEST and path in ("/apps/x", "/apps/x/"):
                return self.out(307, "text/plain", b"", extra=(("location", "/~/login?redirect=/apps/x"),))
            name, ctype = STATIC[path]
            with open(os.path.join(APP, name), "rb") as f:
                return self.out(200, ctype, f.read(), page=name == "index.html")
        if path == "/apps/x/api/state":
            if GUEST:
                return self.err(401, "auth")
            s = copy.deepcopy(STATE)
            s["now"] = int(time.time())
            return self.js(200, s)
        if path == "/":
            return self.out(307, "text/plain", b"", extra=(("location", "/apps/x"),))
        if path.startswith("/apps/x/api/"):
            return self.err(405, "method")
        self.err(404, "not-found")

    def do_POST(self):
        path = self.path.split("?", 1)[0]
        if not path.startswith("/apps/x/api/"):
            return self.err(404, "not-found")
        name = path[len("/apps/x/api/"):]
        if name == "state":
            return self.err(405, "method")
        if name not in SHIP_POSTS + ("add", "config"):
            return self.err(404, "not-found")
        try:
            n = int(self.headers.get("content-length") or 0)
        except ValueError:
            n = 0
        raw = self.rfile.read(max(0, min(n, 1 << 20)))
        if GUEST:
            return self.err(401, "auth")
        if self.headers.get("x-csrf-token") != STATE["csrf"]:
            return self.err(403, "csrf")
        if not (self.headers.get("content-type") or "").startswith("application/json"):
            return self.err(415, "content-type")
        if n > 4096:
            return self.err(413, "too-large")
        try:
            body = json.loads(raw.decode("utf-8"))
        except (ValueError, UnicodeDecodeError):
            return self.err(400, "bad-json")
        tag = apply(name, body)
        if tag:
            return self.err(400, tag)
        self.js(202 if name == "add" else 200, {"ok": True})

    def log_message(self, fmt, *args):
        sys.stderr.write("mock: " + (fmt % args) + "\n")


def main():
    global GUEST
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--port", type=int, default=8099)
    ap.add_argument("--sample", default="state.json", help="JSON file in tools/ui-mock/")
    ap.add_argument("--guest", action="store_true", help="answer as if not logged in (307 / 401)")
    a = ap.parse_args()
    GUEST = a.guest
    load_sample(os.path.basename(a.sample))
    srv = ThreadingHTTPServer(("127.0.0.1", a.port), H)
    print("open http://127.0.0.1:%d/apps/x   (samples: /mock/use/state|empty|trouble|hostile)" % srv.server_address[1],
          flush=True)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
