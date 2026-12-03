#!/usr/bin/env python3
"""httpcheck.py -- the HTTP surface of a RUNNING %x agent, checked against CONTRACT 4.5 on a throwaway ship.

    httpcheck.py --pier P [--port N]

Logs in with the ship's +code (read over conn.sock; never printed, never written anywhere), then walks the
auth / CSRF / content-type / size / decode matrix and every route.  It changes one setting (`refresh`) and
puts it back.  Prints one line per check and exits 1 if any failed.
"""
import argparse
import http.client
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from xgw.ship import Ship                                   # noqa: E402

CSP = ("default-src 'none'; script-src 'self'; style-src 'self'; connect-src 'self'; img-src 'self' data:; "
       "base-uri 'none'; form-action 'none'")


class Idn:
    def __init__(self, pier):
        self.pier = Path(pier).resolve()


def http_port(pier):
    for line in (pier / ".http.ports").read_text().splitlines():
        f = line.split()
        if len(f) >= 3 and f[1] == "insecure" and f[2] == "public":
            return int(f[0])
    raise SystemExit("no public insecure port in .http.ports")


class Client:
    def __init__(self, port):
        self.port, self.cookie = port, None

    def call(self, method, path, body=None, headers=None, auth=True):
        h = dict(headers or {})
        if auth and self.cookie:
            h["cookie"] = self.cookie
        c = http.client.HTTPConnection("127.0.0.1", self.port, timeout=30)
        try:
            c.request(method, path, body=body, headers=h)
            r = c.getresponse()
            data = r.read()
            return r.status, {k.lower(): v for k, v in r.getheaders()}, data
        finally:
            c.close()

    def login(self, code):
        s, h, _ = self.call("POST", "/~/login", body="password=" + code,
                            headers={"content-type": "application/x-www-form-urlencoded"}, auth=False)
        ck = h.get("set-cookie", "")
        if s not in (200, 204, 303, 302) or not ck:
            raise SystemExit("login failed (status %s)" % s)
        self.cookie = ck.split(";")[0]


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--pier", required=True)
    ap.add_argument("--port", type=int)
    ap.add_argument("--dump-state", metavar="FILE", help="also write the agent's state JSON there (csrf blanked)")
    a = ap.parse_args()
    pier = Path(a.pier).resolve()
    if "gwtest-zod" in pier.parts:
        raise SystemExit("refusing to touch %s" % pier)
    port = a.port or http_port(pier)
    cl = Client(port)
    bad = []

    def check(name, ok, detail=""):
        print("%-4s %s%s" % ("ok" if ok else "FAIL", name, (" -- " + detail) if detail and not ok else ""))
        if not ok:
            bad.append(name)

    def err(resp):
        try:
            return json.loads(resp[2]).get("err")
        except ValueError:
            return None

    sec = {"cache-control": "no-store", "x-content-type-options": "nosniff", "referrer-policy": "no-referrer"}

    def secure(h):
        return all(h.get(k) == v for k, v in sec.items())

    # --- not logged in
    r = cl.call("GET", "/apps/x", auth=False)
    check("guest GET /apps/x -> 307 to the login page", r[0] == 307 and r[1].get("location", "").startswith("/~/login?redirect=/apps/x"), "%s %s" % (r[0], r[1].get("location")))
    r = cl.call("GET", "/apps/x/", auth=False)
    check("guest GET /apps/x/ -> 307", r[0] == 307, str(r[0]))
    r = cl.call("GET", "/apps/x/api/state", auth=False)
    check("guest GET /api/state -> 401 auth", r[0] == 401 and err(r) == "auth" and secure(r[1]), "%s %s" % (r[0], r[2][:80]))
    r = cl.call("POST", "/apps/x/api/config", body='{"refresh":7200}', headers={"content-type": "application/json"}, auth=False)
    check("guest POST /api/config -> 401 auth", r[0] == 401 and err(r) == "auth", str(r[0]))
    r = cl.call("GET", "/apps/x/app.js", auth=False)
    check("guest GET /apps/x/app.js -> 200 javascript", r[0] == 200 and "javascript" in r[1].get("content-type", "") and len(r[2]) > 1000 and secure(r[1]), "%s %s" % (r[0], r[1].get("content-type")))
    r = cl.call("GET", "/apps/x/style.css", auth=False)
    check("guest GET /apps/x/style.css -> 200 css", r[0] == 200 and "css" in r[1].get("content-type", "") and len(r[2]) > 500, "%s %s" % (r[0], r[1].get("content-type")))

    # --- logged in
    cl.login(Ship(Idn(pier)).code())
    r = cl.call("GET", "/apps/x")
    check("GET /apps/x -> 200 html, CSP and the three headers", r[0] == 200 and "text/html" in r[1].get("content-type", "") and r[1].get("content-security-policy") == CSP and secure(r[1]) and b"/apps/x/app.js" in r[2], "%s %s" % (r[0], r[1]))
    r = cl.call("GET", "/apps/x/")
    check("GET /apps/x/ -> 200 html", r[0] == 200 and b"/apps/x/app.js" in r[2], str(r[0]))
    r = cl.call("GET", "/apps/x/api/state")
    st = json.loads(r[2]) if r[0] == 200 else {}
    keys = {"our", "now", "registered", "test", "base", "halt", "refresh", "bucket", "bad", "busy", "csrf", "own", "ids", "cold", "adds", "block"}
    check("GET /api/state -> 200 with exactly the keys of CONTRACT 4.6", r[0] == 200 and keys == set(st), "%s missing %s extra %s" % (r[0], sorted(keys - set(st)), sorted(set(st) - keys)))
    own_keys = {"ship", "nym", "x", "state", "why", "handle", "name", "author", "root", "tip", "events", "life", "rift",
                "jael_life", "jael_rift", "match", "fief", "checked", "created", "replies"}
    own = st.get("own") if isinstance(st.get("own"), dict) else {}
    check("state.own has exactly its 20 keys", own_keys == set(own), "missing %s extra %s" % (sorted(own_keys - set(own)), sorted(set(own) - own_keys)))
    check("no key of the removed settled-tip rule", "strict" not in st and all("loose" not in p and "accepted" not in p for p in st.get("ids") or []))
    csrf = st.get("csrf", "")
    if a.dump_state:
        Path(a.dump_state).write_text(json.dumps(dict(st, csrf="0v0"), indent=1) + "\n")
    check("state.csrf is a @uv token", isinstance(csrf, str) and csrf.startswith("0v") and len(csrf) > 20)
    check("state.registered is true", st.get("registered") is True, repr(st.get("registered")))
    was_refresh = st.get("refresh")
    J = {"content-type": "application/json", "x-csrf-token": csrf}

    r = cl.call("POST", "/apps/x/api/config", body='{"refresh":7200}', headers={"content-type": "application/json"})
    check("POST without x-csrf-token -> 403 csrf", r[0] == 403 and err(r) == "csrf", "%s %s" % (r[0], r[2][:80]))
    r = cl.call("POST", "/apps/x/api/config", body='{"refresh":7200}', headers={"content-type": "application/json", "x-csrf-token": "0v0"})
    check("POST with a wrong token -> 403 csrf", r[0] == 403 and err(r) == "csrf", str(r[0]))
    r = cl.call("POST", "/apps/x/api/config", body='{"refresh":7200}', headers={"content-type": "text/plain", "x-csrf-token": csrf})
    check("POST text/plain -> 415 content-type", r[0] == 415 and err(r) == "content-type", str(r[0]))
    r = cl.call("POST", "/apps/x/api/config", body='{"refresh":7200,"pad":"' + "a" * 4096 + '"}', headers=J)
    check("POST of more than 4,096 bytes -> 413 too-large", r[0] == 413 and err(r) == "too-large", str(r[0]))
    r = cl.call("POST", "/apps/x/api/config", body="{not json", headers=J)
    check("POST unparseable -> 400 bad-json", r[0] == 400 and err(r) == "bad-json", str(r[0]))
    r = cl.call("POST", "/apps/x/api/config", body='{"other":1}', headers=J)
    check("POST /config without refresh -> 400 bad-json", r[0] == 400 and err(r) == "bad-json", str(r[0]))
    r = cl.call("POST", "/apps/x/api/config", body='{"strict":true}', headers=J)
    check("POST /config with the removed strict setting alone -> 400 bad-json", r[0] == 400 and err(r) == "bad-json", str(r[0]))
    r = cl.call("POST", "/apps/x/api/accept", body='{"ship":"~sampel-palnet"}', headers=J)
    check("POST /accept (removed) -> 404 not-found", r[0] == 404 and err(r) == "not-found", "%s %s" % (r[0], r[2][:80]))
    r = cl.call("POST", "/apps/x/api/add", body='{"tip":"007"}', headers=J)
    check("POST /add with a non-canonical id -> 400 bad-id", r[0] == 400 and err(r) == "bad-id", "%s %s" % (r[0], r[2][:80]))
    r = cl.call("POST", "/apps/x/api/add", body='{"tip":"9223372036854775808"}', headers=J)
    check("POST /add with an id over 2^63-1 -> 400 bad-id", r[0] == 400 and err(r) == "bad-id", str(r[0]))
    r = cl.call("POST", "/apps/x/api/forget", body='{"ship":"zod"}', headers=J)
    check("POST /forget with a bad ship -> 400 bad-ship", r[0] == 400 and err(r) == "bad-ship", str(r[0]))
    for route in ("recheck", "forget", "unblock"):
        r = cl.call("POST", "/apps/x/api/" + route, body='{"ship":"~sampel-palnet"}', headers=J)
        check("POST /%s for an unknown ship -> 200 ok" % route, r[0] == 200 and json.loads(r[2]).get("ok") is True, "%s %s" % (r[0], r[2][:80]))
    r = cl.call("GET", "/apps/x/api/nothing")
    check("GET /api/nothing -> 404", r[0] == 404 and err(r) == "not-found", str(r[0]))
    r = cl.call("GET", "/apps/x/api/config")
    check("GET /api/config -> 405", r[0] == 405 and err(r) == "method", str(r[0]))
    r = cl.call("POST", "/apps/x/api/state", body="{}", headers=J)
    check("POST /api/state -> 405", r[0] == 405, str(r[0]))

    # --- settings round trip, then restore
    r = cl.call("POST", "/apps/x/api/config", body=json.dumps({"refresh": 10800, "strict": True}), headers=J)
    s2 = json.loads(cl.call("GET", "/apps/x/api/state")[2])
    check("POST /config changes refresh (an unknown key beside it is ignored)", r[0] == 200 and s2.get("refresh") == 10800 and "strict" not in s2, "%s %s" % (r[0], s2.get("refresh")))
    r = cl.call("POST", "/apps/x/api/config", body=json.dumps({"refresh": 1}), headers=J)
    s2 = json.loads(cl.call("GET", "/apps/x/api/state")[2])
    check("refresh is clamped to one hour", s2.get("refresh") == 3600, repr(s2.get("refresh")))
    cl.call("POST", "/apps/x/api/config", body=json.dumps({"refresh": was_refresh}), headers=J)
    s2 = json.loads(cl.call("GET", "/apps/x/api/state")[2])
    check("setting restored", s2.get("refresh") == was_refresh)

    print("failed: %s" % ", ".join(bad) if bad else "all checks passed")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
