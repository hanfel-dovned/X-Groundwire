"""Talking to X (read only): URL -> id, the syndication response -> a classified post, the fetch itself.

`post_of` and `read_response` are the Python twin of desk/lib/x-post (SPEC 5.2), split out of the reference
twin that generated vectors/vectors.json.  Results are (kind, value): ("post", dict) | ("gone", why) |
("junk", why) | ("retry", why).  The tooling never posts: it only reads, and builds an intent URL for the human.
"""
import json
import os
import re
import urllib.error
import urllib.parse
import urllib.request

from .codec import MAX_TEXT, MAX_BODY, MAX_ID, FETCH_TIMEOUT, REAL_BASE, UA, parse_id

_URL = re.compile(r"^(?:https?://)?(?:www\.|mobile\.)?(?:x|twitter)\.com/(?:[A-Za-z0-9_]{1,15}|i(?:/web)?)"
                  r"/status(?:es)?/([0-9]{1,19})(?:[/?#].*)?$")


def url_to_id(text):
    """A post URL or bare digits -> the post id.  The handle in a URL is never used.  Raises ValueError."""
    if not isinstance(text, str):
        raise ValueError("not a post URL or id")
    t = text.strip()
    m = _URL.match(t)
    pid = parse_id(m.group(1) if m else t)
    if pid is None:
        raise ValueError("not a post URL or id")
    return pid


def _s(o, k, mx):
    v = o.get(k) if isinstance(o, dict) else None
    if not isinstance(v, str) or len(v.encode("utf-8")) > mx: return None
    return v
def post_of(jon, want):
    if not isinstance(jon, dict): return ("junk", "not-object")
    if not jon: return ("junk", "empty-object")
    typ = _s(jon, "__typename", 32)
    if typ is None: return ("junk", "no-typename")
    if typ == "TweetTombstone": return ("gone", "tombstone")
    if typ != "Tweet": return ("junk", "typename")
    pid = parse_id(_s(jon, "id_str", 19))
    if pid is None: return ("junk", "id")
    if pid != want: return ("junk", "wrong-id")
    usr = jon.get("user")
    uid = parse_id(_s(usr, "id_str", 19))
    if uid is None: return ("junk", "user-id")
    txt = jon.get("text")
    if not isinstance(txt, str): return ("junk", "text")
    if len(txt.encode("utf-8")) > MAX_TEXT: txt = ""          # a post no grammar matches; never junk
    par = jon.get("in_reply_to_status_id_str")
    if par is None: parent = None
    else:
        parent = parse_id(par)
        if parent is None: return ("junk", "parent")
    ie, ise = jon.get("isEdited"), jon.get("isStaleEdit")
    ec = jon.get("edit_control")
    ids = ec.get("edit_tweet_ids") if isinstance(ec, dict) else None
    if not (isinstance(ie, bool) and isinstance(ise, bool) and isinstance(ids, list)
            and all(isinstance(x, str) for x in ids)):
        return ("junk", "edit-fields")
    edited = ie or ise or ids != [str(pid)]
    cc = jon.get("conversation_count")                        # information only (SPEC 5.2): a missing or odd one is 0
    if isinstance(cc, bool) or not isinstance(cc, int) or cc < 0 or cc > 9999999999: cc = 0
    um = _s(ec, "editable_until_msecs", 13)
    until = int(um) if (um is not None and re.match(r"(0|[1-9][0-9]{0,12})\Z", um)) else 0
    return ("post", dict(id=pid, author=uid, handle=_s(usr, "screen_name", 64) or "",
                         name=_s(usr, "name", 256) or "", text=txt, parent=parent, edited=edited,
                         replies=cc, until=until, created=_s(jon, "created_at", 32) or ""))
def _no_constant(s): raise ValueError("NaN/Infinity are not JSON")
def read_response(want, status, body):
    """status: int HTTP status, or None for transport failure/timeout.  body: bytes or None (no body)."""
    if status is None: return ("retry", "transport")
    if status == 404: return ("gone", "not-found")
    if status == 504 and not body: return ("retry", "transport")     # the runtime's own "could not connect"
    if status == 429: return ("retry", "status-429")
    if 500 <= status <= 599: return ("retry", "status-5xx")
    if status != 200: return ("retry", "status")
    if not body: return ("junk", "empty-body")
    if len(body) > MAX_BODY: return ("junk", "too-large")
    if b"\x00" in body or b"\\u0000" in body: return ("junk", "not-json")
    try:
        jon = json.loads(body.decode("utf-8"), parse_int=lambda s: int(s) if s.isdigit() else -1,
                         parse_constant=_no_constant)
        json.dumps(jon, ensure_ascii=False).encode("utf-8")           # a lone surrogate anywhere is not JSON text
    except Exception: return ("junk", "not-json")
    return post_of(jon, want)


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


def fetch(pid, base=None, mock_dir=None, timeout=FETCH_TIMEOUT):
    """One GET of one post by id -> (kind, value).  mock_dir: read <mock_dir>/<id>.json instead (missing = 404).
    The URL is built from an int, never from text.  Redirects are not followed; there is no retry here."""
    pid = int(pid)
    if not (1 <= pid <= MAX_ID):
        return ("junk", "id")
    if mock_dir is not None:
        try:
            with open(os.path.join(str(mock_dir), "%d.json" % pid), "rb") as fh:
                return read_response(pid, 200, fh.read())
        except FileNotFoundError:
            return read_response(pid, 404, b"")
        except OSError:
            return read_response(pid, None, None)
    url = "%s/tweet-result?id=%d&token=a" % ((base or REAL_BASE).rstrip("/"), pid)
    req = urllib.request.Request(url, headers={"User-Agent": UA, "Accept": "application/json"})
    opener = urllib.request.build_opener(_NoRedirect)
    try:
        with opener.open(req, timeout=timeout) as r:
            status, body = r.status, r.read(MAX_BODY + 1)
    except urllib.error.HTTPError as e:
        try:
            body = e.read(MAX_BODY + 1)
        except Exception:
            body = b""
        status = e.code
        e.close()
    except Exception:
        return read_response(pid, None, None)
    return read_response(pid, status, body)


def intent_url(text, in_reply_to=None):
    """A prefilled X composer for the HUMAN to post from.  Nothing here posts."""
    q = [("text", text)]
    if in_reply_to is not None:
        q.insert(0, ("in_reply_to", str(int(in_reply_to))))
    return "https://x.com/intent/post?" + urllib.parse.urlencode(q, quote_via=urllib.parse.quote)
