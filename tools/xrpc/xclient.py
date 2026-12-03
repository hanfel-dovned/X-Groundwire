"""The X API v2 search client: the only code that spends money.

One method, `search`, over `/2/tweets/search/recent` (the last 7 days) or `/2/tweets/search/all` (full archive).
It follows `next_token`, never logs or returns the bearer token, and turns every failure into an `XError` with a
`kind` the worker can act on: `rate` (wait until `.until`), `auth` (the token is bad), `transient`, `bad`.
X has renamed fields in its newer docs (`post.fields`, `referenced_posts`); both spellings are read.
"""
import html
import json
import time
import urllib.error
import urllib.parse
import urllib.request

UA = "groundwire-xrpc/0.1"
FIELDS = "author_id,conversation_id,created_at,referenced_tweets,note_tweet"
MAX_BODY = 4 * 1024 * 1024


class XError(Exception):
    def __init__(self, kind, msg, until=None):
        super().__init__(msg)
        self.kind, self.until = kind, until


def iso(ms):
    return time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(ms // 1000))


class Client:
    def __init__(self, token, base="https://api.x.com", timeout=30, page_cap=20):
        if not token:
            raise ValueError("no X API bearer token")
        self._token = token
        self.base = base.rstrip("/")
        self.timeout = timeout
        self.page_cap = page_cap
        self.reads = 0               # posts returned (what X bills), this process

    def __repr__(self):
        return "Client(base=%r)" % self.base

    def _get(self, path, params):
        url = "%s%s?%s" % (self.base, path, urllib.parse.urlencode(params))
        req = urllib.request.Request(url, headers={"Authorization": "Bearer " + self._token, "User-Agent": UA,
                                                   "Accept": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=self.timeout) as r:
                body = r.read(MAX_BODY + 1)
        except urllib.error.HTTPError as e:
            hdr = e.headers
            try:
                e.read()
            except Exception:
                pass
            e.close()
            if e.code == 429:
                until = None
                reset = hdr.get("x-rate-limit-reset") if hdr else None
                ra = hdr.get("retry-after") if hdr else None
                if reset and reset.isdigit():
                    until = int(reset) * 1000
                elif ra and ra.isdigit():
                    until = int(time.time() * 1000) + int(ra) * 1000
                raise XError("rate", "X rate limit or usage cap (429)",
                             until or int(time.time() * 1000) + 60000) from None
            if e.code in (401, 403):
                raise XError("auth", "X rejected the token or this endpoint (HTTP %d)" % e.code) from None
            if e.code >= 500:
                raise XError("transient", "X HTTP %d" % e.code) from None
            raise XError("bad", "X HTTP %d" % e.code) from None
        except (urllib.error.URLError, OSError, TimeoutError) as e:
            raise XError("transient", "network: %s" % e.__class__.__name__) from None
        if len(body) > MAX_BODY:
            raise XError("transient", "X response too large")
        try:
            jon = json.loads(body)
        except ValueError:
            raise XError("transient", "X answered non-JSON") from None
        if not isinstance(jon, dict):
            raise XError("transient", "X answered a non-object")
        return jon

    def search(self, query, start_ms, full=False, end_ms=None):
        """All posts matching `query` created at or after start_ms. Returns a list of dicts
        {id, author, conversation, parent, text}. Raises XError."""
        path = "/2/tweets/search/all" if full else "/2/tweets/search/recent"
        params = {"query": query, "max_results": 500 if full else 100, "start_time": iso(start_ms),
                  "tweet.fields": FIELDS}
        if end_ms is not None:
            params["end_time"] = iso(end_ms)
        out = []
        for _ in range(self.page_cap):
            jon = self._get(path, params)
            for p in jon.get("data") or []:
                q = _post(p)
                if q is not None:
                    out.append(q)
            self.reads += len(jon.get("data") or [])
            tok = (jon.get("meta") or {}).get("next_token")
            if not isinstance(tok, str) or not tok:
                return out
            params["next_token"] = tok
            if full:
                time.sleep(1.05)        # full-archive search allows one request per second
        raise XError("transient", "more than %d pages for one query" % self.page_cap)


def _id(v):
    if isinstance(v, str) and v.isdigit() and 1 <= len(v) <= 19 and v[0] != "0":
        n = int(v)
        if n < (1 << 63):
            return n
    return None


def _post(p):
    if not isinstance(p, dict):
        return None
    pid, author, conv = _id(p.get("id")), _id(p.get("author_id")), _id(p.get("conversation_id"))
    if None in (pid, author, conv):
        return None
    parent = None
    refs = p.get("referenced_tweets") or p.get("referenced_posts") or []
    if isinstance(refs, list):
        for r in refs:
            if isinstance(r, dict) and r.get("type") == "replied_to":
                parent = _id(r.get("id"))
    nt = p.get("note_tweet") or p.get("note_post")
    text = nt.get("text") if isinstance(nt, dict) and isinstance(nt.get("text"), str) else p.get("text")
    text = html.unescape(text) if isinstance(text, str) else ""
    return dict(id=pid, author=author, conversation=conv, parent=parent, text=text)
