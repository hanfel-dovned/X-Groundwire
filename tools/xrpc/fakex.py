"""A fake X API v2 search service over an xgw mock directory, for tests and local end-to-end runs.

It answers `/2/tweets/search/{recent,all}` for the query shapes the node sends (`(conversation_id:R from:A) OR
...`), newest first, paginated, with a required bearer token. `fail_next` makes the next requests fail with a
chosen status, to exercise the node's error handling. It never serves the token back.
"""
import json
import os
import re
import threading
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

_PAIR = re.compile(r"conversation_id:(\d+) from:(\d+)")


def _load(d, pid):
    try:
        with open(os.path.join(d, "%d.json" % pid), encoding="utf-8") as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return None


def _conversation(d, obj, depth=0):
    par = obj.get("in_reply_to_status_id_str")
    if not par or depth > 64:
        return int(obj["id_str"])
    up = _load(d, int(par))
    return _conversation(d, up, depth + 1) if up and up.get("__typename") == "Tweet" else int(par)


def _ms(s):
    return int(datetime.strptime(s, "%Y-%m-%dT%H:%M:%S.%fZ").replace(tzinfo=timezone.utc).timestamp() * 1000)


def _start(s):
    return int(datetime.strptime(s, "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=timezone.utc).timestamp() * 1000)


class _H(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def _send(self, status, obj, headers=()):
        body = json.dumps(obj).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        for k, v in headers:
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        srv = self.server
        u = urlsplit(self.path)
        q = {k: v[0] for k, v in parse_qs(u.query).items()}
        srv.requests.append((u.path, q))
        if self.headers.get("Authorization") != "Bearer " + srv.token:
            return self._send(401, {"title": "Unauthorized"})
        if srv.fail_next:
            status, headers = srv.fail_next.pop(0)
            return self._send(status, {"title": "fail"}, headers)
        if u.path not in ("/2/tweets/search/recent", "/2/tweets/search/all"):
            return self._send(404, {"title": "Not Found"})
        pairs = {(int(r), int(a)) for r, a in _PAIR.findall(q.get("query", ""))}
        start = _start(q["start_time"]) if "start_time" in q else 0
        hits = []
        for n in os.listdir(srv.dir):
            if not n.endswith(".json"):
                continue
            obj = _load(srv.dir, int(n[:-5]))
            if not obj or obj.get("__typename") != "Tweet":
                continue
            conv = _conversation(srv.dir, obj)
            who = int(obj["user"]["id_str"])
            if srv.ignore_from:                      # a misbehaving X: the `from:` part is not applied
                who = dict(pairs).get(conv, who)
            if (conv, who) not in pairs or _ms(obj["created_at"]) < start:
                continue
            if "is:reply" in q.get("query", "") and "-is:reply" not in q.get("query", "") \
                    and not obj.get("in_reply_to_status_id_str"):
                continue
            p = {"id": obj["id_str"], "text": obj["text"], "author_id": obj["user"]["id_str"],
                 "conversation_id": str(conv), "created_at": obj["created_at"]}
            if obj.get("in_reply_to_status_id_str"):
                p["referenced_tweets"] = [{"type": "replied_to", "id": obj["in_reply_to_status_id_str"]}]
            hits.append(p)
        hits.sort(key=lambda p: -int(p["id"]))
        off = int(q.get("next_token", "0"))
        size = srv.page_size or int(q.get("max_results", "100"))
        page = hits[off:off + size]
        meta = {"result_count": len(page)}
        if off + size < len(hits):
            meta["next_token"] = str(off + size)
        self._send(200, {"data": page, "meta": meta} if page else {"meta": meta})

    def log_message(self, *a):
        pass


def make_server(d, token, port=0, page_size=None):
    srv = ThreadingHTTPServer(("127.0.0.1", port), _H)
    srv.daemon_threads = True
    srv.dir, srv.token, srv.page_size = str(d), token, page_size
    srv.requests, srv.fail_next = [], []
    srv.ignore_from = False
    return srv


def serve(d, token, port):
    srv = make_server(d, token, port)
    t = threading.Thread(target=srv.serve_forever, daemon=True)
    t.start()
    return srv
