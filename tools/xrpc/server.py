"""The node's HTTP API. Read-only GETs, JSON out, ids as decimal strings. See docs/RPC.md for the contract.

  GET /v1/health                       node status
  GET /v1/thread/<root>                the author's posts under a root; asking about a new root registers it
  GET /v1/changes?since=N[&limit=M][&root=R...]   the change feed, oldest first
"""
import json
import threading
import time
from collections import defaultdict, deque
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

from xgw.codec import parse_id

from . import VERSION
from .store import now_ms

MAX_LIMIT = 1000
MAX_ROOT_FILTER = 64


class RateLimiter:
    def __init__(self, per_hour):
        self.per_hour = per_hour
        self.hits = defaultdict(deque)
        self.lock = threading.Lock()

    def allow(self, key):
        t = time.time()
        with self.lock:
            q = self.hits[key]
            while q and t - q[0] > 3600:
                q.popleft()
            if len(q) >= self.per_hour:
                return False
            q.append(t)
            return True


def _ids(rows):
    return [{"id": str(i), "parent": None if p is None else str(p), "event": bool(e)} for i, p, e, _ in rows]


class Handler(BaseHTTPRequestHandler):
    server_version = "groundwire-xrpc/" + VERSION
    protocol_version = "HTTP/1.1"

    def _send(self, status, obj, headers=()):
        body = (json.dumps(obj, separators=(",", ":")) + "\n").encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        for k, v in headers:
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(body)

    def _client(self):
        if self.server.trust_proxy:
            fwd = self.headers.get("X-Forwarded-For")
            if fwd:
                return fwd.split(",")[-1].strip()
        return self.client_address[0]

    def do_POST(self):
        self._send(405, {"error": "method"}, [("Allow", "GET")])

    do_PUT = do_DELETE = do_PATCH = do_POST

    def do_GET(self):
        u = urlsplit(self.path)
        parts = [p for p in u.path.split("/") if p]
        try:
            if parts == ["v1", "health"]:
                return self._health()
            if len(parts) == 3 and parts[:2] == ["v1", "thread"]:
                return self._thread(parts[2])
            if parts == ["v1", "changes"]:
                return self._changes(parse_qs(u.query, max_num_fields=MAX_ROOT_FILTER + 4))
        except ValueError:
            return self._send(400, {"error": "bad-query"})
        self._send(404, {"error": "not-found"})

    def _health(self):
        st, node = self.server.store, self.server.node
        err = st.get("x_error") or None
        self._send(200, {
            "ok": not err and not node.paused() and node.budget_ok(),
            "version": VERSION,
            "head": st.head(),
            "roots": st.count_roots(),
            "last_poll": st.geti("poll_ok") or None,
            "interval_s": node.interval // 1000,
            "paused_until": st.geti("pause_until") if node.paused() else None,
            "reads_today": node.reads_today(),
            "daily_cap": node.daily_cap,
            "x_error": err,
            "now": now_ms(),
        })

    def _thread(self, raw):
        root = parse_id(raw)
        if root is None:
            return self._send(400, {"error": "bad-id"})
        st = self.server.store
        r = st.root(root)
        if r is None:
            if st.count_roots() >= self.server.max_roots:
                return self._send(503, {"error": "full"}, [("Retry-After", "3600")])
            if not self.server.limiter.allow(self._client()):
                return self._send(429, {"error": "too-many-new-roots"}, [("Retry-After", "600")])
            st.add_root(root)
            return self._send(202, {"root": str(root), "status": "pending"}, [("Retry-After", "5")])
        st.touch(root)
        if r["state"] == "invalid":
            return self._send(404, {"root": str(root), "status": "invalid", "reason": r["reason"]})
        if r["state"] != "ready":
            return self._send(202, {"root": str(root), "status": "pending"}, [("Retry-After", "5")])
        self._send(200, {"root": str(root), "author": str(r["author"]), "status": "ready",
                         "head": st.head(), "posts": _ids(st.thread(root))})

    def _changes(self, q):
        since = int((q.get("since") or ["0"])[0])
        limit = int((q.get("limit") or [str(MAX_LIMIT)])[0])
        if since < 0 or not 1 <= limit <= MAX_LIMIT:
            raise ValueError
        roots = []
        for v in q.get("root") or []:
            pid = parse_id(v)
            if pid is None:
                raise ValueError
            roots.append(pid)
        if len(roots) > MAX_ROOT_FILTER:
            raise ValueError
        rows, more = self.server.store.changes(since, limit, roots)
        st = self.server.store
        self._send(200, {
            "head": st.head(),
            "next": rows[-1][0] if rows else since,
            "more": more,
            "posts": [{"seq": s, "root": str(r), "id": str(i), "parent": None if p is None else str(p),
                       "event": bool(e)} for s, r, i, p, e in rows],
        })

    def log_message(self, fmt, *args):
        if self.server.verbose:
            super().log_message(fmt, *args)


def make_server(store, node, host="127.0.0.1", port=8790, max_roots=10000, new_roots_per_hour=30,
                trust_proxy=False, verbose=False):
    srv = ThreadingHTTPServer((host, port), Handler)
    srv.daemon_threads = True
    srv.store, srv.node = store, node
    srv.max_roots = max_roots
    srv.limiter = RateLimiter(new_roots_per_hour)
    srv.trust_proxy = trust_proxy
    srv.verbose = verbose
    return srv
