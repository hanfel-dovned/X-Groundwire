"""mock.py: the mock X server's three behaviours, the canary, and the post-editing commands."""
import json
import os
import shutil
import tempfile
import threading
import unittest
import urllib.error
import urllib.request

from xgw import codec, mock, xapi

from .support import FIXTURES, V, slurp


class MockServer(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.mkdtemp(prefix="xgw-test-")
        self.srv = mock.make_server(self.d, 0)
        self.base = "http://127.0.0.1:%d" % self.srv.server_address[1]
        self.t = threading.Thread(target=self.srv.serve_forever, daemon=True)
        self.t.start()

    def tearDown(self):
        self.srv.shutdown()
        self.srv.server_close()
        shutil.rmtree(self.d)

    def get(self, path, ua="test"):
        req = urllib.request.Request(self.base + path, headers={"User-Agent": ua} if ua else {})
        if not ua:
            req.remove_header("User-agent")
            opener = urllib.request.build_opener()
            opener.addheaders = []
        else:
            opener = urllib.request.build_opener()
        try:
            with opener.open(req, timeout=10) as r:
                return r.status, r.headers.get("Content-Type"), r.read()
        except urllib.error.HTTPError as e:
            with e:
                return e.code, e.headers.get("Content-Type"), e.read()

    def test_post_is_200_json(self):
        root = mock.post(self.d, 42, "alice", "gm Groundwire")
        self.assertEqual(root, 2000000000000000000)
        status, ctype, body = self.get("/tweet-result?id=%d&token=a" % root)
        self.assertEqual((status, ctype), (200, "application/json"))
        with open(os.path.join(self.d, "%d.json" % root), "rb") as fh:
            self.assertEqual(body, fh.read())                            # served byte for byte

    def test_missing_is_404_html(self):
        status, ctype, _ = self.get("/tweet-result?id=5&token=a")
        self.assertEqual((status, ctype), (404, "text/html"))
        self.assertEqual(self.get("/tweet-result?id=007&token=a")[0], 404)
        self.assertEqual(self.get("/other")[0], 404)

    def test_no_user_agent_is_400(self):
        root = mock.post(self.d, 42, "alice", "gm Groundwire")
        self.assertEqual(self.get("/tweet-result?id=%d&token=a" % root, ua=None)[0], 400)

    def test_canary_is_always_served(self):
        status, ctype, body = self.get("/tweet-result?id=20&token=a")
        self.assertEqual((status, ctype), (200, "application/json"))
        self.assertEqual(json.loads(body), V["fixtures"]["canary"])
        mock.tombstone(self.d, 20)                                       # a file for id 20 changes nothing
        self.assertEqual(xapi.fetch(20, base=self.base)[0], "post")

    def test_xapi_fetch_over_http(self):
        root = mock.post(self.d, 42, "alice", "gm Groundwire", now_ms=1796036723000)
        kind, val = xapi.fetch(root, base=self.base)
        self.assertEqual(kind, "post")
        self.assertEqual((val["id"], val["author"], val["handle"], val["name"], val["text"], val["parent"],
                          val["edited"], val["replies"]), (root, 42, "alice", "Alice", "gm Groundwire", None, False, 0))
        self.assertEqual(xapi.fetch(root + 1, base=self.base), ("gone", "not-found"))
        mock.tombstone(self.d, root)
        self.assertEqual(xapi.fetch(root, base=self.base), ("gone", "tombstone"))


class MockPosts(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.mkdtemp(prefix="xgw-test-")

    def tearDown(self):
        shutil.rmtree(self.d)

    def fetch(self, pid):
        return xapi.fetch(pid, mock_dir=self.d)

    def test_post_shape_matches_the_fixtures(self):
        root = mock.post(self.d, 42, "alice", "gm Groundwire")
        reply = mock.post(self.d, 42, "alice", V["identity"]["life1"]["spawn_text"], reply_to=root)
        self.assertEqual((root, reply), (2000000000000000000, 2000000000000000111))
        got_root = json.loads(slurp(os.path.join(self.d, "%d.json" % root)))
        got_reply = json.loads(slurp(os.path.join(self.d, "%d.json" % reply)))
        self.assertEqual(sorted(got_root), sorted(V["fixtures"]["root"]))
        self.assertEqual(sorted(got_reply), sorted(V["fixtures"]["spawn"]))
        for k in ("user", "edit_control"):
            self.assertEqual(sorted(got_reply[k]), sorted(V["fixtures"]["spawn"][k]))
        self.assertEqual(got_root["conversation_count"], 1)              # the reply bumped its parent
        self.assertEqual(got_reply["in_reply_to_status_id_str"], str(root))
        self.assertNotIn("in_reply_to_status_id_str", got_root)
        self.assertNotIn(b"\n", slurp(os.path.join(self.d, "%d.json" % root), True))
        kind, val = self.fetch(reply)
        self.assertEqual((kind, val["parent"], val["edited"], val["replies"]), ("post", root, False, 0))
        self.assertEqual(self.fetch(root)[1]["replies"], 1)

    def test_rm_tombstone_edit_set_replies(self):
        root = mock.post(self.d, 42, "alice", "groundwire")
        a = mock.post(self.d, 42, "alice", "one", reply_to=root)
        b = mock.post(self.d, 43, "bob", "two", reply_to=root)
        self.assertEqual(self.fetch(root)[1]["replies"], 2)
        mock.set_replies(self.d, root, 0)
        self.assertEqual(self.fetch(root)[1]["replies"], 0)
        mock.edit(self.d, a)
        self.assertTrue(self.fetch(a)[1]["edited"])
        mock.tombstone(self.d, b)
        self.assertEqual(self.fetch(b), ("gone", "tombstone"))
        self.assertEqual(slurp(os.path.join(self.d, "%d.json" % b)),
                         slurp(os.path.join(FIXTURES, "tombstone.json")))
        mock.rm(self.d, a)
        self.assertEqual(self.fetch(a), ("gone", "not-found"))
        for bad in (lambda: mock.rm(self.d, a), lambda: mock.edit(self.d, b), lambda: mock.set_replies(self.d, root, -1),
                    lambda: mock.post(self.d, 42, "alice", "x", reply_to=999), lambda: mock.post(self.d, 42, "a b", "x")):
            with self.assertRaises(mock.MockError):
                bad()

    def test_ids_only_grow(self):
        ids = [mock.post(self.d, 42, "alice", "groundwire %d" % i) for i in range(4)]
        self.assertEqual(ids, sorted(set(ids)))
        mock.rm(self.d, ids[1])
        self.assertGreater(mock.post(self.d, 42, "alice", "again"), ids[-1])
        self.assertTrue(all(codec.parse_id(str(i)) == i for i in ids))

    def test_canary_constant_is_the_fixture(self):
        self.assertEqual(mock.CANARY, slurp(os.path.join(FIXTURES, "canary.json")))
        self.assertEqual(mock.TOMBSTONE, slurp(os.path.join(FIXTURES, "tombstone.json")))


if __name__ == "__main__":
    unittest.main()
