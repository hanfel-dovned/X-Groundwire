"""A mock X: posts as files `<dir>/<id>.json` in the syndication shape (CONTRACT 6.1), and an HTTP server
that serves them the way the embed backend does.

Used by the tests, by `xgw --mock-x DIR` (files read directly) and, through `xgw mock serve`, by an agent in
test mode (`%api-base http://127.0.0.1:<port>`).  Three behaviours of the real endpoint are kept: a post is
200 `application/json`; a missing id is 404 `text/html`; a request without a User-Agent is 400.  Id 20 (the
canary) is always served from the built-in canary post.
"""
import json
import os
import re
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

from .codec import CANARY_ID, MAX_ID, parse_id

FIRST_ID = 2000000000000000000
STEP = 111
TOMBSTONE = ('{"__typename":"TweetTombstone","tombstone":{"text":{"entities":[],"rtl":false,'
             '"text":"This post was deleted by the post author. Learn more"}}}')
CANARY = ('{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z",'
          '"display_text_range":[0,24],"entities":{},"id_str":"20","text":"just setting up my twttr",'
          '"user":{"id_str":"12","name":"jack","screen_name":"jack","is_blue_verified":false,'
          '"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["20"],'
          '"editable_until_msecs":"1142976014000","edits_remaining":"5","is_edit_eligible":true},'
          '"conversation_count":19264,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false}')
_NAME = re.compile(r"([1-9][0-9]{0,18})\.json\Z")


class MockError(Exception):
    pass


def _path(d, pid):
    pid = int(pid)
    if not (1 <= pid <= MAX_ID):
        raise MockError("post id out of range")
    return os.path.join(str(d), "%d.json" % pid)


def _dump(obj):
    return json.dumps(obj, separators=(",", ":"), ensure_ascii=False)


def _load(d, pid):
    try:
        with open(_path(d, pid), "r", encoding="utf-8") as fh:
            obj = json.load(fh)
    except FileNotFoundError:
        raise MockError("no post %d in %s" % (int(pid), d)) from None
    if not isinstance(obj, dict) or obj.get("__typename") != "Tweet":
        raise MockError("post %d is not a Tweet (tombstoned?)" % int(pid))
    return obj


def _store(d, pid, text):
    os.makedirs(str(d), exist_ok=True)
    tmp = _path(d, pid) + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write(text)
    os.replace(tmp, _path(d, pid))


def ids(d):
    out = []
    try:
        for n in os.listdir(str(d)):
            m = _NAME.match(n)
            if m:
                out.append(int(m.group(1)))
    except FileNotFoundError:
        pass
    return sorted(out)


def post(d, author_id, handle, text, reply_to=None, name=None, now_ms=None):
    """Write a new post; a reply bumps its parent's conversation_count.  Returns the new id."""
    author_id = int(author_id)
    if not re.match(r"[A-Za-z0-9_]{1,15}\Z", handle or ""):
        raise MockError("--handle is 1..15 of [A-Za-z0-9_]")
    parent = None
    if reply_to is not None:
        parent = _load(d, reply_to)
    have = [i for i in ids(d) if i != CANARY_ID]
    pid = max(have + [FIRST_ID - STEP]) + STEP
    if pid > MAX_ID:
        raise MockError("out of ids")
    now_ms = int(time.time() * 1000) if now_ms is None else int(now_ms)
    created = time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime(now_ms // 1000)) + ".%03dZ" % (now_ms % 1000)
    obj = {"__typename": "Tweet", "lang": "en", "favorite_count": 0, "created_at": created,
           "display_text_range": [0, len(text)], "entities": {}, "id_str": str(pid), "text": text,
           "user": {"id_str": str(author_id), "name": name or handle.capitalize(), "screen_name": handle,
                    "is_blue_verified": False, "profile_image_shape": "Circle", "verified": False},
           "edit_control": {"edit_tweet_ids": [str(pid)], "editable_until_msecs": str(now_ms + 3600000),
                            "edits_remaining": "5", "is_edit_eligible": True},
           "conversation_count": 0, "news_action_type": "conversation", "isEdited": False, "isStaleEdit": False}
    if parent is not None:
        obj["in_reply_to_status_id_str"] = parent["id_str"]
        obj["in_reply_to_user_id_str"] = parent["user"]["id_str"]
        obj["in_reply_to_screen_name"] = parent["user"]["screen_name"]
        parent["conversation_count"] = int(parent.get("conversation_count", 0)) + 1
        _store(d, reply_to, _dump(parent))
    _store(d, pid, _dump(obj))
    return pid


def rm(d, pid):
    try:
        os.unlink(_path(d, pid))
    except FileNotFoundError:
        raise MockError("no post %d in %s" % (int(pid), d)) from None


def tombstone(d, pid):
    _store(d, pid, TOMBSTONE)


def edit(d, pid):
    obj = _load(d, pid)
    obj["isEdited"] = True
    obj["isStaleEdit"] = True
    obj["edit_control"]["edit_tweet_ids"] = [obj["id_str"], str(int(obj["id_str"]) + 1)]
    _store(d, pid, _dump(obj))


def set_replies(d, pid, n):
    n = int(n)
    if n < 0:
        raise MockError("a reply count is not negative")
    obj = _load(d, pid)
    obj["conversation_count"] = n
    _store(d, pid, _dump(obj))


def fake_url(handle, pid):
    return "https://x.com/%s/status/%d" % (handle, int(pid))


class _Handler(BaseHTTPRequestHandler):
    server_version = "xgw-mock-x"
    protocol_version = "HTTP/1.1"

    def _send(self, status, ctype, body):
        self.send_response(status)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        u = urlsplit(self.path)
        if not self.headers.get("User-Agent"):
            return self._send(400, "text/html", b"<html>Bad Request</html>")
        pid = parse_id((parse_qs(u.query).get("id") or [""])[0]) if u.path == "/tweet-result" else None
        if pid is None:
            return self._send(404, "text/html", b"<html>Not Found</html>")
        if pid == CANARY_ID:
            return self._send(200, "application/json", CANARY.encode("utf-8"))
        try:
            with open(_path(self.server.mock_dir, pid), "rb") as fh:
                body = fh.read()
        except OSError:
            return self._send(404, "text/html", b"<html>Not Found</html>")
        self._send(200, "application/json", body)

    def log_message(self, fmt, *args):
        if getattr(self.server, "verbose", False):
            sys.stderr.write("mock-x: %s\n" % (fmt % args))


def make_server(d, port=8787, host="127.0.0.1", verbose=False):
    """A bound mock X server (call .serve_forever(); .server_address[1] is the port)."""
    srv = ThreadingHTTPServer((host, port), _Handler)
    srv.daemon_threads = True
    srv.mock_dir = str(d)
    srv.verbose = verbose
    return srv


def serve(d, port=8787):
    srv = make_server(d, port, verbose=True)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        srv.server_close()
