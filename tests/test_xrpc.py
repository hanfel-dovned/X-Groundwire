"""xrpc: the X RPC node, end to end against a fake X API v2 (tools/xrpc/fakex.py) and the xgw mock embed endpoint."""
import json
import os
import shutil
import tempfile
import threading
import time
import unittest
import urllib.error
import urllib.request

from xgw import mock
from xrpc import fakex
from xrpc.node import Node, batches
from xrpc.server import make_server
from xrpc.store import Store, now_ms
from xrpc.xclient import Client

from .support import FIXTURES

TOKEN = "test-bearer-token-do-not-leak"
with open(os.path.join(FIXTURES, "spawn.json"), encoding="utf-8") as _fh:
    SPAWN_TEXT = json.load(_fh)["text"]
with open(os.path.join(FIXTURES, "rekey.json"), encoding="utf-8") as _fh:
    REKEY_TEXT = json.load(_fh)["text"]


class NodeTest(unittest.TestCase):
    node_kw = {}
    srv_kw = {}
    token = TOKEN

    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="xrpc-test-")
        self.d = os.path.join(self.tmp, "x")
        os.mkdir(self.d)
        self.synd = mock.make_server(self.d, 0)
        self.fx = fakex.make_server(self.d, TOKEN)
        for s in (self.synd, self.fx):
            threading.Thread(target=s.serve_forever, daemon=True).start()
        self.store = Store(os.path.join(self.tmp, "db.sqlite3"))
        self.client = Client(self.token, base="http://127.0.0.1:%d" % self.fx.server_address[1])
        kw = dict(synd_base="http://127.0.0.1:%d" % self.synd.server_address[1], interval=3600)
        kw.update(self.node_kw)
        self.node = Node(self.store, self.client, **kw)
        self.srv = make_server(self.store, self.node, port=0, **self.srv_kw)
        threading.Thread(target=self.srv.serve_forever, daemon=True).start()
        self.base = "http://127.0.0.1:%d" % self.srv.server_address[1]

    def tearDown(self):
        for s in (self.srv, self.synd, self.fx):
            s.shutdown()
            s.server_close()
        shutil.rmtree(self.tmp)

    def get(self, path, method="GET"):
        req = urllib.request.Request(self.base + path, method=method)
        try:
            with urllib.request.urlopen(req, timeout=10) as r:
                return r.status, json.loads(r.read()), dict(r.headers)
        except urllib.error.HTTPError as e:
            body = e.read()
            e.close()
            return e.code, json.loads(body), dict(e.headers)

    def thread_of(self, author=42, handle="alice"):
        root = mock.post(self.d, author, handle, "groundwire")
        spawn = mock.post(self.d, author, handle, SPAWN_TEXT, reply_to=root)
        return root, spawn

    def ready(self, root):
        self.assertEqual(self.get("/v1/thread/%d" % root)[0], 202)
        self.node.step()
        st, j, _ = self.get("/v1/thread/%d" % root)
        self.assertEqual(st, 200, j)
        return j


class Thread(NodeTest):
    def test_register_backfill_and_serve_ids_only(self):
        root, spawn = self.thread_of()
        chat = mock.post(self.d, 42, "alice", "gm everyone", reply_to=spawn)
        other = mock.post(self.d, 77, "mallory", SPAWN_TEXT, reply_to=root)       # not the author
        st, j, h = self.get("/v1/thread/%d" % root)
        self.assertEqual((st, j["status"]), (202, "pending"))
        self.assertEqual(h.get("Retry-After"), "5")
        j = self.ready(root)
        self.assertEqual(j["author"], "42")
        self.assertEqual([(p["id"], p["parent"], p["event"]) for p in j["posts"]],
                         [(str(spawn), str(root), True), (str(chat), str(spawn), False)])
        self.assertNotIn(str(other), json.dumps(j))
        for p in j["posts"]:                                                      # ids and flags, never text
            self.assertEqual(set(p), {"id", "parent", "event"})
        full = [q for path, q in self.fx.requests if path == "/2/tweets/search/all"]
        self.assertEqual(len(full), 1)                                            # backfill is full-archive
        self.assertIn("start_time", full[0])                                      # never X's 30-day default
        self.assertTrue(all(" is:reply -is:retweet" in q["query"] for _, q in self.fx.requests))

    def test_other_authors_are_dropped_even_if_x_returns_them(self):
        self.fx.ignore_from = True
        root, spawn = self.thread_of()
        other = mock.post(self.d, 77, "mallory", SPAWN_TEXT, reply_to=root)
        self.ready(root)
        self.assertEqual([p["id"] for p in self.get("/v1/changes?since=0")[1]["posts"]], [str(spawn)])
        self.assertTrue(any(int(q["query"].count("from:42")) for _, q in self.fx.requests))
        self.assertNotIn(str(other), json.dumps(self.get("/v1/thread/%d" % root)[1]))

    def test_invalid_roots(self):
        a = mock.post(self.d, 42, "alice", "gm groundwire")
        b = mock.post(self.d, 42, "alice", "groundwire", reply_to=a)
        c = 2999999999999999999                                                   # does not exist
        for pid in (a, b, c):
            self.assertEqual(self.get("/v1/thread/%d" % pid)[0], 202)
        self.node.step()
        got = {pid: self.get("/v1/thread/%d" % pid) for pid in (a, b, c)}
        self.assertEqual({k: (v[0], v[1]["reason"]) for k, v in got.items()},
                         {a: (404, "root-text"), b: (404, "root-is-a-reply"), c: (404, "root-not-found")})
        self.assertEqual(self.fx.requests, [])                                    # validation costs nothing

    def test_case_and_whitespace_in_root(self):
        root = mock.post(self.d, 42, "alice", "\n Groundwire \n")
        self.get("/v1/thread/%d" % root)
        self.node.step()
        self.assertEqual(self.get("/v1/thread/%d" % root)[0], 200)

    def test_bad_requests(self):
        self.assertEqual(self.get("/v1/thread/0")[0], 400)
        self.assertEqual(self.get("/v1/thread/01")[0], 400)
        self.assertEqual(self.get("/v1/thread/99999999999999999999")[0], 400)
        self.assertEqual(self.get("/v1/changes?since=-1")[0], 400)
        self.assertEqual(self.get("/v1/changes?limit=0")[0], 400)
        self.assertEqual(self.get("/v1/changes?root=abc")[0], 400)
        self.assertEqual(self.get("/v1/nope")[0], 404)
        self.assertEqual(self.get("/v1/health", method="POST")[0], 405)


class Changes(NodeTest):
    def test_new_event_reaches_the_feed(self):
        root, spawn = self.thread_of()
        self.ready(root)
        head = self.get("/v1/health")[1]["head"]
        self.assertEqual(head, 1)
        rekey = mock.post(self.d, 42, "alice", REKEY_TEXT, reply_to=spawn)
        self.node.step(force_poll=True)
        st, j, _ = self.get("/v1/changes?since=%d" % head)
        self.assertEqual(st, 200)
        self.assertEqual([(p["root"], p["id"], p["parent"], p["event"]) for p in j["posts"]],
                         [(str(root), str(rekey), str(spawn), True)])
        self.assertEqual((j["head"], j["next"], j["more"]), (2, 2, False))
        self.assertEqual(self.fx.requests[-1][0], "/2/tweets/search/recent")      # routine polls are recent

    def test_overlap_rereads_do_not_duplicate(self):
        root, spawn = self.thread_of()
        self.ready(root)
        for _ in range(3):
            self.node.step(force_poll=True)
        self.assertEqual(self.get("/v1/changes?since=0")[1]["head"], 1)

    def test_paging_and_root_filter(self):
        r1, s1 = self.thread_of(42, "alice")
        r2, s2 = self.thread_of(43, "bob")
        self.ready(r1)
        self.ready(r2)
        j = self.get("/v1/changes?since=0&limit=1")[1]
        self.assertEqual((len(j["posts"]), j["next"], j["more"]), (1, 1, True))
        j = self.get("/v1/changes?since=1&limit=1")[1]
        self.assertEqual((len(j["posts"]), j["next"], j["more"]), (1, 2, False))
        j = self.get("/v1/changes?since=0&root=%d" % r2)[1]
        self.assertEqual([p["id"] for p in j["posts"]], [str(s2)])

    def test_catch_up_after_long_downtime_uses_full_archive(self):
        root, spawn = self.thread_of()
        self.ready(root)
        self.store.put("poll_start", now_ms() - 7 * 86400000)
        self.node.step(force_poll=True)
        self.assertEqual(self.fx.requests[-1][0], "/2/tweets/search/all")

    def test_batching_covers_every_root_once(self):
        pairs = [(2000000000000000000 + i, 1000000000000000000 + i) for i in range(40)]
        got = batches(pairs, 512)
        self.assertGreater(len(got), 1)
        self.assertTrue(all(len(q) <= 512 for q, _ in got))
        self.assertEqual([p for _, b in got for p in b], pairs)


class Paging(NodeTest):
    def setUp(self):
        super().setUp()
        self.fx.page_size = 1

    def test_backfill_follows_next_token(self):
        root, spawn = self.thread_of()
        a = mock.post(self.d, 42, "alice", "one", reply_to=spawn)
        b = mock.post(self.d, 42, "alice", "two", reply_to=a)
        j = self.ready(root)
        self.assertEqual([p["id"] for p in j["posts"]], [str(spawn), str(a), str(b)])


class Failures(NodeTest):
    def test_rate_limit_pauses_and_retries_the_window(self):
        root, spawn = self.thread_of()
        self.ready(root)
        rekey = mock.post(self.d, 42, "alice", REKEY_TEXT, reply_to=spawn)
        reset = int(time.time()) + 3600
        self.fx.fail_next.append((429, [("x-rate-limit-reset", str(reset))]))
        self.node.step(force_poll=True)
        h = self.get("/v1/health")[1]
        self.assertFalse(h["ok"])
        self.assertEqual(h["paused_until"], reset * 1000)
        n = len(self.fx.requests)
        self.node.step(force_poll=True)
        self.assertEqual(len(self.fx.requests), n)                                # paused: no request at all
        self.store.put("pause_until", 0)
        self.node.step(force_poll=True)
        self.assertIn(str(rekey), [p["id"] for p in self.get("/v1/changes?since=0")[1]["posts"]])
        self.assertTrue(self.get("/v1/health")[1]["ok"])

    def test_server_error_keeps_the_window(self):
        root, spawn = self.thread_of()
        self.ready(root)
        before = self.store.geti("poll_start")
        rekey = mock.post(self.d, 42, "alice", REKEY_TEXT, reply_to=spawn)
        self.fx.fail_next.append((503, []))
        self.node.step(force_poll=True)
        self.assertEqual(self.store.geti("poll_start"), before)
        self.node.step(force_poll=True)
        self.assertIn(str(rekey), [p["id"] for p in self.get("/v1/changes?since=0")[1]["posts"]])

    def test_backfill_failure_retries(self):
        root, spawn = self.thread_of()
        self.get("/v1/thread/%d" % root)
        self.fx.fail_next.append((503, []))
        self.node.step()
        self.assertEqual(self.get("/v1/thread/%d" % root)[0], 202)
        self.store.set_root(root, next_try=0)
        self.node.step()
        self.assertEqual(self.get("/v1/thread/%d" % root)[0], 200)


class BadToken(NodeTest):
    token = "wrong-token"

    def test_rejected_token_is_reported_not_leaked(self):
        root, spawn = self.thread_of()
        self.get("/v1/thread/%d" % root)
        self.node.step()
        h = self.get("/v1/health")[1]
        self.assertFalse(h["ok"])
        self.assertIn("auth", h["x_error"])
        self.assertIsNotNone(h["paused_until"])
        blob = json.dumps([self.get(p)[1] for p in ("/v1/health", "/v1/thread/%d" % root, "/v1/changes")])
        self.assertNotIn("wrong-token", blob)
        self.assertNotIn("wrong-token", repr(self.client))
        self.assertEqual(self.fx.requests[0][1].get("query", "").count("from:42"), 1)


class Budget(NodeTest):
    node_kw = {"daily_cap": 1}

    def test_daily_cap_stops_paid_work(self):
        root, spawn = self.thread_of()
        self.ready(root)                                                          # backfill reads 1 post (replies only)
        n = len(self.fx.requests)
        self.node.step(force_poll=True)
        self.assertEqual(len(self.fx.requests), n)
        h = self.get("/v1/health")[1]
        self.assertEqual((h["reads_today"], h["ok"]), (1, False))


class Clock(unittest.TestCase):
    def test_created_at_is_utc(self):
        from xrpc.node import iso_ms
        self.assertEqual(iso_ms("1970-01-01T00:00:01.500Z"), 1500)
        self.assertEqual(iso_ms("2006-03-21T00:00:01Z"), 1142899201000)
        self.assertIsNone(iso_ms("yesterday"))


class Limits(NodeTest):
    srv_kw = {"new_roots_per_hour": 2, "max_roots": 3}

    def test_new_root_rate_limit_and_capacity(self):
        self.assertEqual(self.get("/v1/thread/2000000000000000001")[0], 202)
        self.assertEqual(self.get("/v1/thread/2000000000000000002")[0], 202)
        st, _, h = self.get("/v1/thread/2000000000000000003")
        self.assertEqual((st, h.get("Retry-After")), (429, "600"))
        self.assertEqual(self.get("/v1/thread/2000000000000000001")[0], 202)    # known roots are not limited
        self.srv.limiter.per_hour = 100
        self.assertEqual(self.get("/v1/thread/2000000000000000004")[0], 202)
        self.assertEqual(self.get("/v1/thread/2000000000000000005")[0], 503)     # full


if __name__ == "__main__":
    unittest.main()
