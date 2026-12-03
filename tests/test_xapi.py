"""xapi.py: all 74 fetch classifications of vectors.json (posts compared field by field), URL -> id, fetch."""
import json
import os
import shutil
import tempfile
import unittest
from urllib.parse import parse_qs, urlsplit

from xgw import xapi

from .support import FIXTURES, V

POST_FIELDS = ["id", "author", "handle", "name", "text", "parent", "edited", "replies", "until", "created"]


def body_of(f):
    if "body_repeat" in f:
        return f["body_repeat"]["byte"].encode("utf-8") * f["body_repeat"]["count"]
    return None if f["body"] is None else f["body"].encode("utf-8")


class Fetch(unittest.TestCase):
    def test_all_fetch_vectors(self):
        self.assertEqual(len(V["fetch"]), 74)
        n_posts = 0
        for f in V["fetch"]:
            with self.subTest(name=f["name"]):
                kind, val = xapi.read_response(int(f["want"]), f["status"], body_of(f))
                if f["expect"][0] == "post":
                    n_posts += 1
                    self.assertEqual(kind, "post")
                    e = f["expect_post"]
                    self.assertEqual(sorted(val), sorted(POST_FIELDS))
                    self.assertEqual(sorted(e), sorted(POST_FIELDS))
                    self.assertEqual(val["id"], int(e["id"]))
                    self.assertEqual(val["author"], int(e["author"]))
                    self.assertEqual(val["parent"], None if e["parent"] is None else int(e["parent"]))
                    for k in ("handle", "name", "text", "edited", "replies", "until", "created"):
                        self.assertEqual(val[k], e[k], k)
                        self.assertIs(type(val[k]), type(e[k]), k)
                else:
                    self.assertEqual([kind, val], f["expect"])
        self.assertGreater(n_posts, 5)

    def test_every_class_and_why_is_covered(self):
        whys = {tuple(f["expect"]) for f in V["fetch"]}
        for need in (("gone", "not-found"), ("gone", "tombstone"), ("retry", "transport"), ("retry", "status-429"),
                     ("retry", "status-5xx"), ("retry", "status"), ("junk", "empty-body"), ("junk", "too-large"),
                     ("junk", "not-json"), ("junk", "not-object"), ("junk", "empty-object"), ("junk", "no-typename"),
                     ("junk", "typename"), ("junk", "id"), ("junk", "wrong-id"), ("junk", "user-id"),
                     ("junk", "text"), ("junk", "parent"), ("junk", "edit-fields")):
            self.assertIn(need, whys)
        self.assertNotIn(("junk", "replies"), whys)             # the reply count can no longer make a post unusable

    def test_the_reply_count_is_information_only(self):
        """SPEC 5.2: conversation_count is optional.  Missing, mistyped or over-long it is 0, never junk."""
        fx = json.loads(json.dumps(V["fixtures"]["spawn"]))
        want = int(fx["id_str"])
        base = xapi.post_of(fx, want)
        self.assertEqual((base[0], base[1]["replies"]), ("post", 0))
        for odd in ("0", "7", 0.5, -1, -0.0, True, False, None, [], {}, 10 ** 10, 1e3):
            b = dict(fx, conversation_count=odd)
            kind, val = xapi.post_of(b, want)
            self.assertEqual((kind, val), ("post", base[1]), repr(odd))
        b = dict(fx)
        del b["conversation_count"]
        self.assertEqual(xapi.post_of(b, want), base)
        for n in (1, 7, 9999999999):                          # control: a plain count is kept
            kind, val = xapi.post_of(dict(fx, conversation_count=n), want)
            self.assertEqual((kind, val), ("post", dict(base[1], replies=n)))

    def test_transport(self):
        self.assertEqual(xapi.read_response(5, None, None), ("retry", "transport"))
        self.assertEqual(xapi.read_response(5, 504, None), ("retry", "transport"))
        self.assertEqual(xapi.read_response(5, 504, b""), ("retry", "transport"))
        self.assertEqual(xapi.read_response(5, 504, b"<html>"), ("retry", "status-5xx"))

    def test_fetch_from_a_directory(self):
        d = tempfile.mkdtemp(prefix="xgw-test-")
        try:
            shutil.copy(os.path.join(FIXTURES, "spawn.json"), os.path.join(d, "2000000000000000111.json"))
            shutil.copy(os.path.join(FIXTURES, "tombstone.json"), os.path.join(d, "7.json"))
            shutil.copy(os.path.join(FIXTURES, "spawn.json"), os.path.join(d, "8.json"))
            kind, val = xapi.fetch(2000000000000000111, mock_dir=d)
            self.assertEqual((kind, val["author"], val["parent"]), ("post", 42, 2000000000000000000))
            self.assertEqual(xapi.fetch(5, mock_dir=d), ("gone", "not-found"))
            self.assertEqual(xapi.fetch(7, mock_dir=d), ("gone", "tombstone"))
            self.assertEqual(xapi.fetch(8, mock_dir=d), ("junk", "wrong-id"))
            self.assertEqual(xapi.fetch(0, mock_dir=d), ("junk", "id"))
            self.assertEqual(xapi.fetch(2 ** 63, mock_dir=d), ("junk", "id"))
        finally:
            shutil.rmtree(d)

    def test_fetch_transport_failure(self):
        self.assertEqual(xapi.fetch(5, base="http://127.0.0.1:1", timeout=5), ("retry", "transport"))


class Urls(unittest.TestCase):
    ACCEPT = [
        ("2000000000000000111", 2000000000000000111),
        (" 20 ", 20),
        ("https://x.com/alice/status/2000000000000000111", 2000000000000000111),
        ("http://x.com/alice/status/123", 123),
        ("x.com/alice/status/123", 123),
        ("https://twitter.com/alice/status/123", 123),
        ("https://www.x.com/alice/status/123", 123),
        ("https://mobile.twitter.com/alice/status/123", 123),
        ("https://x.com/alice/statuses/123", 123),
        ("https://x.com/i/status/123", 123),
        ("https://x.com/i/web/status/123", 123),
        ("https://x.com/alice/status/123?s=20&t=abc", 123),
        ("https://x.com/alice/status/123/photo/1", 123),
        ("https://x.com/alice/status/123#m", 123),
        ("https://x.com/a_B9/status/9223372036854775807", 2 ** 63 - 1),
    ]
    REJECT = [
        "", "abc", "0", "007", "-5", "12345678901234567890", "9223372036854775808",
        "https://x.com/alice/status/", "https://x.com/alice/status/0", "https://x.com/alice/status/007",
        "https://x.com/alice/status/12x", "https://x.com/alice/status/9223372036854775808",
        "https://x.com/alice", "https://x.com/alice/likes/123", "https://x.com/way_too_long_handle_/status/123",
        "https://evil.example/alice/status/123", "https://x.com.evil.example/alice/status/123",
        "https://notx.com/alice/status/123", "ftp://x.com/alice/status/123",
        "https://x.com/alice/status/123 456", "see https://x.com/alice/status/123",
        "https://x.com/al ice/status/123", "https://x.com//status/123", None, 123,
    ]

    def test_accept(self):
        for text, want in self.ACCEPT:
            with self.subTest(text=text):
                self.assertEqual(xapi.url_to_id(text), want)

    def test_reject(self):
        for text in self.REJECT:
            with self.subTest(text=text):
                with self.assertRaises(ValueError):
                    xapi.url_to_id(text)

    def test_intent_url(self):
        text = V["identity"]["life1"]["spawn_text"]
        u = urlsplit(xapi.intent_url(text, 2000000000000000000))
        self.assertEqual((u.scheme, u.netloc, u.path), ("https", "x.com", "/intent/post"))
        q = parse_qs(u.query)
        self.assertEqual(q, {"in_reply_to": ["2000000000000000000"], "text": [text]})
        self.assertIn("%25spawn%0A%0A.", u.query)                        # the blank line survives
        self.assertIn("%0A", u.query)                                    # newlines survive, never '+'
        self.assertNotIn("+", u.query)
        self.assertNotIn("in_reply_to", xapi.intent_url("groundwire"))


if __name__ == "__main__":
    unittest.main()
