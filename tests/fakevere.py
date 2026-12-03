"""A stand-in for `gw-vere`, for offline tests of the xgw commands.  NOT a runtime.

`gw-vere eval`           answers the one expression the tooling sends (the name of a public pass).
`gw-vere ... -c pier`    "boots": checks the feed file, fetches the gateway's lamp table, creates the pier,
`gw-vere ... pier`       writes .http.ports, then answers khan strands on pier/.urb/conn.sock by matching
                         their text, with a small imitation of the %x agent (test mode only: it reads posts
                         from the mock X server it was pointed at, with the same Python verifier).

Knobs (environment): FAKE_ZUSE, FAKE_JAEL_REFUSES=1 (never registered), FAKE_KERNEL_LIES=1 (eval gives a
wrong name), FAKE_OUR=<@p> (the ship claims another name), FAKE_NO_COMMIT=1 (Clay drops every commit).
"""
import json
import os
import re
import signal
import socket
import sys
import threading
import time
import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer

from xgw import codec, keys, mnemonym, noun as N, obphon, verify, xapi
from xgw.ship import STRAND_HEAD

YES, NO = 0, 1


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    if argv[:1] == ["eval"]:
        return _eval(sys.stdin.read())
    return _run(argv)


def _eval(src):
    m = re.search(r"fig:ex:\(com:nu:cric:crypto (0x[0-9a-f.]+)\)", src)
    if not m:
        sys.stdout.write("eval: bail: %exit\n")
        return 1
    sp = codec.split_pass(int(m.group(1).replace(".", ""), 16))
    who = codec.fig(sp[0], sp[2]) if sp else None
    if who is None:
        sys.stdout.write("eval: bail: %exit\n")
        return 1
    if os.environ.get("FAKE_KERNEL_LIES"):
        who ^= 1 << 100
    sys.stdout.write("lite: arvo formula 0\r\neval (run):\n\x1b[38;5;244m%s\x1b[0m\r\n" % keys.hoon_ud(who))
    return 0


def _opt(argv, flag):
    return argv[argv.index(flag) + 1] if flag in argv else None


def _run(argv):
    with open("fake-argv.json", "a") as fh:
        fh.write(json.dumps(argv) + "\n")
    first = "-c" in argv
    pier = _opt(argv, "-c") if first else argv[-1]
    meta_path = os.path.join(pier, ".fake.json")
    if first:
        feed_file = _opt(argv, "-k")
        if feed_file is None or "-G" in argv:
            print("fake: the feed must come by file")
            return 1
        try:
            feed = N.cue(keys.uw_dec(open(feed_file).read()))
            (_two, _nul), (who, (rift, ((life, ring), _end))) = feed
            pas = keys.ring_to_pass(ring)
            sp = codec.split_pass(pas)
            if codec.fig(sp[0], sp[2]) != who or obphon.num_to_patp(who) != "~" + _opt(argv, "-w"):
                raise ValueError
        except Exception:
            print("dawn: invalid private keys")
            return 1
        try:
            req = urllib.request.Request(_opt(argv, "--gateway") + "/_~_/=lamp=/j", headers={"User-Agent": "fake"})
            if urllib.request.urlopen(req, timeout=10).read() != b"\x02":
                raise ValueError
        except Exception:
            print("curl: failed to fetch")
            return 1
        os.makedirs(os.path.join(pier, ".urb"))
        meta = {"who": obphon.num_to_patp(who), "pass": "%x" % pas, "life": life, "rift": rift, "desks": ["base"],
                "aeon": {}, "running": False, "registered": False, "base": "", "ids": {},
                "adds": {}, "own": None, "committed": []}
    else:
        if not os.path.isdir(os.path.join(pier, ".urb")):
            print("fake: no such pier")
            return 1
        meta = json.load(open(meta_path))
    ship = FakeShip(pier, meta, meta_path)
    ship.save()
    http_port = int(_opt(argv, "--http-port") or 8080)
    web = HTTPServer(("127.0.0.1", http_port), _Web)
    web.ship = ship
    threading.Thread(target=web.serve_forever, daemon=True).start()
    with open(os.path.join(pier, ".http.ports"), "w") as fh:
        fh.write("%d insecure public\n%d insecure loopback\n" % (http_port, 12321))
    cwd = os.getcwd()
    os.chdir(pier)
    try:
        os.unlink(os.path.join(".urb", "conn.sock"))
    except OSError:
        pass
    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(os.path.join(".urb", "conn.sock"))
    os.chdir(cwd)
    srv.listen(8)
    signal.signal(signal.SIGTERM, lambda *_: os._exit(0))
    print("fake: pier live")
    sys.stdout.flush()
    while True:
        c, _ = srv.accept()
        try:
            ship.serve(c)
        except Exception as e:
            print("fake: connection error %s" % e.__class__.__name__)
        finally:
            c.close()


class _Web(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path.startswith("/apps/x") and self.server.ship.m["running"]:
            self.send_response(307)
            self.send_header("Location", "/~/login?redirect=/apps/x")
        else:
            self.send_response(404)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def log_message(self, *a):
        pass


class Goof(Exception):
    pass


class FakeShip:
    def __init__(self, pier, meta, meta_path):
        self.pier, self.m, self.meta_path = pier, meta, meta_path

    def save(self):
        with open(self.meta_path, "w") as fh:
            json.dump(self.m, fh)

    # ---- wire
    def serve(self, c):
        head = _recvn(c, 5)
        req = N.cue(_recvn(c, int.from_bytes(head[1:5], "little")))
        rid, (tag, rest) = req
        if tag != N.tas("fyrd"):
            return c.sendall(N.newt_encode((rid, (N.tas("bail"), 0))))
        _desk, (_name, (_out, (_in, (body, _beams)))) = rest
        try:
            val = self.strand(N.from_cord(body))
            reply = (rid, (N.tas("avow"), (0, (N.tas("noun"), val))))
        except Goof as e:
            tang = N.nlist([(N.tas("leaf"), N.nlist(str(e).encode()))])
            reply = (rid, (N.tas("avow"), (1, (N.tas(e.args[1] if len(e.args) > 1 else "fake-crash"), tang))))
        self.save()
        c.sendall(N.newt_encode(reply))

    # ---- strands, matched by their text
    def strand(self, src):
        if not src.startswith(STRAND_HEAD):
            raise Goof("no envelope")
        b = src[len(STRAND_HEAD):].strip()
        m = self.m
        if b == "(pure:m !>('ok'))":
            return N.cord("ok")
        if b == "(pure:m !>((scot %p our)))":
            return N.cord(os.environ.get("FAKE_OUR") or m["who"])
        if b == "(pure:m !>(zuse))":
            return int(os.environ.get("FAKE_ZUSE") or 408)
        if "(set desk) %cd" in b:
            return N.nlist(N.tas(d) for d in m["desks"])
        if "%kiln-merge" in b:
            if "x" not in m["desks"]:
                m["desks"].append("x")
                m["aeon"]["x"] = 1
            return N.cord("ok")
        if "%kiln-mount" in b:
            os.makedirs(os.path.join(self.pier, "x", "mar"), exist_ok=True)
            for rel in ("sys.kelvin", "desk.bill", "mar/kelvin.hoon", "mar/bill.hoon", "mar/hoon.hoon"):
                with open(os.path.join(self.pier, "x", rel), "w") as fh:
                    fh.write("::  from %base\n")
            return N.cord("ok")
        if "cass:clay %cw" in b:
            if "x" not in m["aeon"]:
                raise Goof("no desk")
            return m["aeon"]["x"]
        if "%kiln-commit" in b:
            self.commit()
            return N.cord("ok")
        if "%kiln-install" in b:
            if "app/x.hoon" in m["committed"] and not m["running"]:
                m["running"] = True
                m["registered"] = not os.environ.get("FAKE_JAEL_REFUSES")
            return N.cord("ok")
        if "%gu /" in b:
            return YES if m["running"] else NO
        mm = re.search(r"%gx /\(scot %p our\)/x/\(scot %da now\)/(.+?)/(noun|json)\)", b)
        if mm:
            if not m["running"]:
                raise Goof("agent not running")
            path = re.sub(r"\(scot %ud ([0-9.]+)\)", lambda g: g.group(1).replace(".", ""), mm.group(1))
            path = re.sub(r"\(scot %p (~[a-z-]+)\)", lambda g: g.group(1), path)
            if not re.match(r"[a-z0-9~/-]+\Z", path):
                raise Goof("not a path the agent has")
            return self.peek(path, mm.group(2))
        mm = re.search(r"\(poke-our %x %noun !>\((\[.*\])\)\)", b)
        if mm:
            if not m["running"]:
                raise Goof("agent not running", "poke-fail")
            self.poke(mm.group(1))
            return N.cord("ok")
        if "/code/" in b:
            return N.cord("~sampel-ticlyt-migfun-falmel")
        mm = re.search(r"\(poke \[(~[a-z-]+) %hood\] %helm-hi", b)
        if mm:
            rec = m["ids"].get(mm.group(1))
            if not (rec and rec["status"] == "verified" and "set-timeout" in b):
                raise Goof("timeout", "timeout")
            return N.cord("ok")
        raise Goof("the fake ship does not know this strand")

    def commit(self):
        m = self.m
        root = os.path.join(self.pier, "x")
        files = []
        for d, _, names in os.walk(root):
            for n in names:
                files.append(os.path.relpath(os.path.join(d, n), root).replace(os.sep, "/"))
        ok = all("." in os.path.basename(f) and ("mar/%s.hoon" % f.rsplit(".", 1)[1]) in files for f in files)
        if ok and sorted(files) != m["committed"] and not os.environ.get("FAKE_NO_COMMIT"):
            m["committed"] = sorted(files)
            m["aeon"]["x"] += 1

    # ---- the imitation agent
    def fetch(self, pid):
        return xapi.fetch(pid, base=self.m["base"], timeout=10)

    def own(self):
        m = self.m
        who = obphon.patp_to_num(m["who"])
        sp = codec.split_pass(int(m["pass"], 16))
        blank = {"ship": m["who"], "nym": mnemonym.nym_of(who), "x": True, "state": "pending", "why": None,
                 "handle": None, "name": None, "author": None,
                 "root": str(codec.parse_dat(sp[2])[1]), "tip": str(sp[3]), "events": None, "life": None, "rift": None,
                 "jael_life": m["life"], "jael_rift": m["rift"], "match": None, "fief": None, "checked": None,
                 "created": None, "replies": None}
        if m["own"] is None and m["base"]:
            o = dict(blank, state="failed")
            try:
                p = verify.verify_chain(self.fetch, claim=(who, int(m["pass"], 16)), test=True)
                o.update(state="verified", handle=p["handle"] or None, name=p["name"] or None, author=str(p["author"]),
                         root=str(p["root"]), tip=str(p["tip"]), events=len(p["chain"]), life=p["life"],
                         rift=p["rift"], fief=_fief(p["fief"]), checked=int(time.time()),
                         created=p["created"] or None, replies=p["replies"],
                         match=(p["life"] == m["life"] and p["rift"] == m["rift"]))
            except verify.ChainError as e:
                o["why"] = e.tag
            m["own"] = o
        return m["own"] or blank

    def peek(self, path, mark):
        m = self.m
        if path == "registered":
            return YES if m["registered"] else NO
        if path == "own":
            return N.cord(json.dumps(self.own()))
        if path == "state":
            st = {"our": m["who"], "now": int(time.time()), "registered": m["registered"], "test": bool(m["base"]),
                  "base": m["base"], "halt": None, "refresh": 86400, "bucket": {"tokens": 60, "cap": 60}, "bad": 0,
                  "busy": {"jobs": 0, "queued": 0}, "own": self.own(), "ids": list(m["ids"].values()), "cold": [],
                  "adds": list(m["adds"].values()), "block": []}
            return N.cord(json.dumps(st))
        if path.startswith("peer/"):
            return N.cord(json.dumps(m["ids"].get(path[5:])))
        if path.startswith("add/"):
            return N.cord(json.dumps(m["adds"].get(path[4:])))
        raise Goof("no such peek")

    def poke(self, noun):
        m = self.m
        f = noun.strip("[]").split()
        tag = f[0]
        if tag == "%api-base":
            url = f[1].strip("'")
            if url.startswith(("http://127.0.0.1:", "http://localhost:")) and len(url) <= 128:
                if m["base"] == "":
                    m["ids"], m["adds"], m["own"] = {}, {}, None
                m["base"] = url
        elif tag == "%add":
            if len(f) != 2:
                return                                    # a malformed action is ignored, like the agent does
            tip = int(f[1].replace(".", ""))
            add = {"tip": str(tip), "at": int(time.time()), "state": "failed", "ship": None, "why": None}
            try:
                p = verify.verify_chain(self.fetch, tip=tip, test=True)
                ship = obphon.num_to_patp(p["who"])
                old = m["ids"].get(ship)
                rel = None if old is None else verify.relate([int(c) for c in old["chain"]], p["chain"])
                if ship == m["who"]:
                    add["why"] = "ours"
                elif rel == "behind":
                    add["why"] = "regress"
                elif rel == "lose":                       # SPEC 7.1: the later branch of a fork is ignored
                    old["rival"] = str(p["tip"])
                    add["why"] = "conflict"
                else:
                    m["ids"][ship] = {
                        "ship": ship, "nym": p["nym"], "handle": p["handle"] or None, "name": p["name"] or None,
                        "author": str(p["author"]), "root": str(p["root"]), "tip": str(p["tip"]),
                        "chain": [str(c) for c in p["chain"]], "events": len(p["chain"]), "life": p["life"],
                        "rift": p["rift"], "fief": _fief(p["fief"]), "created": p["created"] or None,
                        "replies": p["replies"], "status": "verified", "attested": False, "source": "manual",
                        "checking": False, "first": old["first"] if old else add["at"], "checked": add["at"],
                        "tried": add["at"], "due": add["at"] + 86400, "strikes": 0,
                        "rival": old["tip"] if rel == "win" else (old["rival"] if old else None), "why": None}
                    add.update(state="verified", ship=ship)
            except verify.ChainError as e:
                add["why"] = e.tag
            m["adds"][str(tip)] = add
        elif tag in ("%recheck", "%forget"):
            rec = m["ids"].get(f[1])
            if rec is None:
                return
            if tag == "%forget":
                rec["status"] = "forgot"
            elif tag == "%recheck":
                rec["checked"] = rec["tried"] = int(time.time())
        else:
            raise Goof("unknown poke", "poke-fail")


def _fief(f):
    return None if f is None else "%d.%d.%d.%d:%d" % ((f[0] >> 24) & 255, (f[0] >> 16) & 255, (f[0] >> 8) & 255,
                                                       f[0] & 255, f[1])


def _recvn(c, n):
    buf = b""
    while len(buf) < n:
        chunk = c.recv(n - len(buf))
        if not chunk:
            raise ConnectionError("closed")
        buf += chunk
    return buf


if __name__ == "__main__":
    sys.exit(main())
