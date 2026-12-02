"""verify.py: all 84 walk scenarios of vectors.json, and the tooling's V8 helpers (settled, verify_chain)."""
import json
import os
import unittest

from xgw import codec, mnemonym, obphon, verify, xapi

from .support import FIXTURES, V, hx

I = V["identity"]
FLAWS = {"count", "pass", "dat", "kelvin", "name", "xtr", "nym", "event-id", "author", "edited", "link",
         "no-event", "root-text", "root-id", "text", "ugn", "cry", "fief", "order", "op"}


def post(q):
    return dict(id=int(q["id"]), author=int(q["author"]), handle=q["handle"], name=q["name"], text=q["text"],
                parent=None if q["parent"] is None else int(q["parent"]), edited=q["edited"],
                replies=int(q["replies"]), until=int(q["until"]), created=q["created"])


def claim(c):
    return None if c is None else (hx(c["who_hex"]), hx(c["pass"]))


class Walk(unittest.TestCase):
    def test_all_scenarios(self):
        self.assertEqual(len(V["walk"]), 84)
        seen = set()
        for s in V["walk"]:
            with self.subTest(name=s["name"]):
                r = verify.walk(claim(s["claim"]), [post(q) for q in s["posts_tip_first"]], mnemonym.nym_of,
                                s["test_mode"])
                e = s["expect"]
                if e["result"] == "flaw":
                    self.assertEqual(r, ("flaw", e["value"]))
                    seen.add(e["value"])
                elif e["result"] == "need":
                    self.assertEqual(r, ("need", int(e["value"])))
                else:
                    self.assertEqual(r[0], "ok")
                    p = r[1]
                    self.assertEqual(sorted(p), sorted(["who", "pas", "nym", "life", "rift", "fief", "sponsor",
                                                        "author", "handle", "name", "root", "tip", "chain",
                                                        "replies", "until"]))
                    self.assertEqual(p["who"], hx(e["who_hex"]))
                    self.assertEqual(obphon.num_to_patp(p["who"]), e["who"])
                    self.assertEqual(p["pas"], hx(e["pass"]))
                    self.assertEqual(p["nym"], e["nym"])
                    self.assertEqual((p["life"], p["rift"]), (e["life"], e["rift"]))
                    self.assertEqual(p["fief"], None if e["fief"] is None else (e["fief"]["ip"], e["fief"]["port"]))
                    self.assertEqual(None if p["sponsor"] is None else obphon.num_to_patp(p["sponsor"]), e["sponsor"])
                    self.assertEqual(p["author"], int(e["author"]))
                    self.assertEqual((p["handle"], p["name"]), (e["handle"], e["name"]))
                    self.assertEqual((p["root"], p["tip"]), (int(e["root"]), int(e["tip"])))
                    self.assertEqual(p["chain"], [int(c) for c in e["chain"]])
                    self.assertEqual((p["replies"], p["until"]), (e["replies"], e["until"]))
        self.assertEqual(seen, FLAWS)                                    # every one of the 20 flaw tags

    def test_points(self):
        """SPEC 6.4: the point a proof stands for, against identity.point_life1 / point_life3."""
        by = {s["name"]: s for s in V["walk"]}
        for name, pt in (("life1-claim-ok", I["point_life1"]), ("life3-claim-ok", I["point_life3"])):
            s = by[name]
            p = verify.walk(claim(s["claim"]), [post(q) for q in s["posts_tip_first"]], mnemonym.nym_of)[1]
            self.assertEqual((p["rift"], p["life"]), (int(pt["rift"]), int(pt["life"])))
            self.assertEqual(list(pt["keys"]), [str(p["life"])])
            k = pt["keys"][str(p["life"])]
            self.assertEqual((k["crypto_suite"], hx(k["pass"])), (2, p["pas"]))
            self.assertEqual(None if p["sponsor"] is None else obphon.num_to_patp(p["sponsor"]), pt["sponsor"])
            if pt["fief"] is None:
                self.assertIsNone(p["fief"])
            else:
                ip = p["fief"][0]
                self.assertEqual("%d.%d.%d.%d" % (ip >> 24, (ip >> 16) & 255, (ip >> 8) & 255, ip & 255),
                                 pt["fief"]["if"])
                self.assertEqual(p["fief"][1], pt["fief"]["port"])

    def test_check_claim(self):
        l1 = I["life1"]
        who, pas = hx(I["who_hex"]), hx(l1["pass"])
        r = verify.check_claim((who, pas), mnemonym.nym_of)
        self.assertEqual(r, ("ok", (hx(I["ugn"]), hx(l1["cry"]), hx(I["dat"]), int(I["root_id"]), int(l1["tip"]),
                                    I["nym"])))
        self.assertEqual(verify.check_claim((who, 5), mnemonym.nym_of), ("flaw", "pass"))
        self.assertEqual(verify.check_claim((who ^ (1 << 90), pas), mnemonym.nym_of), ("flaw", "name"))
        self.assertEqual(verify.check_claim((who, pas), lambda w: None), ("flaw", "nym"))
        fk = V["dat_foreign_kelvin"]
        pas2 = codec.make_pass(hx(I["ugn"]), hx(l1["cry"]), hx(fk["dat"]), int(l1["tip"]))
        self.assertEqual(verify.check_claim((who, pas2), mnemonym.nym_of), ("flaw", "kelvin"))
        low = codec.make_pass(hx(I["ugn"]), hx(l1["cry"]), hx(I["dat"]), int(I["root_id"]))
        self.assertEqual(verify.check_claim((who, low), mnemonym.nym_of), ("flaw", "xtr"))


class Settled(unittest.TestCase):
    def test_truth_table(self):
        for replies in (0, 1):
            for accept in (False, True):
                for strict in (False, True):
                    want = not (replies > 0 and not accept and strict)
                    self.assertEqual(verify.settled({"replies": replies}, accept, strict), want)

    def test_default_is_strict(self):
        self.assertFalse(verify.settled({"replies": 1}))
        self.assertTrue(verify.settled({"replies": 0}))
        self.assertFalse(verify.settled({"replies": 3}, False))
        self.assertTrue(verify.settled({"replies": 3}, True))


def fixture_fetch(names):
    """A fetch over fixture files, keyed by their id_str."""
    posts = {}
    for n in names:
        with open(os.path.join(FIXTURES, n + ".json"), "rb") as fh:
            raw = fh.read()
        posts[int(json.loads(raw)["id_str"])] = raw
    return lambda pid: xapi.read_response(pid, 200 if pid in posts else 404, posts.get(pid, b""))


class VerifyChain(unittest.TestCase):
    WHO = hx(I["who_hex"])

    def test_spawn_fixture(self):
        p = verify.verify_chain(fixture_fetch(["root", "spawn"]), claim=(self.WHO, hx(I["life1"]["pass"])))
        self.assertEqual((p["who"], p["life"], p["rift"], p["replies"], p["loose"]), (self.WHO, 1, 0, 0, False))
        p2 = verify.verify_chain(fixture_fetch(["root", "spawn"]), tip=int(I["life1"]["tip"]))
        self.assertEqual((p2["who"], p2["pas"]), (self.WHO, hx(I["life1"]["pass"])))

    def test_spawn_replied_is_unsettled_by_default(self):
        f = fixture_fetch(["root", "spawn-replied"])
        cl = (self.WHO, hx(I["life1"]["pass"]))
        with self.assertRaises(verify.ChainError) as cm:
            verify.verify_chain(f, claim=cl)
        self.assertEqual(cm.exception.tag, "unsettled")
        with self.assertRaises(verify.ChainError):
            verify.verify_chain(f, tip=int(I["life1"]["tip"]), strict=True)

    def test_spawn_replied_loose_when_not_strict(self):
        p = verify.verify_chain(fixture_fetch(["root", "spawn-replied"]), claim=(self.WHO, hx(I["life1"]["pass"])),
                                strict=False)
        self.assertEqual((p["replies"], p["loose"]), (1, True))

    def test_spawn_replied_accept(self):
        for strict in (True, False):
            p = verify.verify_chain(fixture_fetch(["root", "spawn-replied"]), tip=int(I["life1"]["tip"]),
                                    strict=strict, accept=True)
            self.assertEqual((p["replies"], p["loose"]), (1, False))

    def test_life3(self):
        p = verify.verify_chain(fixture_fetch(["root", "spawn-replied", "rekey", "breach"]),
                                claim=(self.WHO, hx(I["life3"]["pass"])))
        self.assertEqual((p["life"], p["rift"], p["fief"], p["sponsor"]), (3, 1, (0xcb007107, 31337), self.WHO))
        self.assertEqual(p["chain"], [int(c) for c in I["life3"]["chain"]])

    def test_failures(self):
        cl = (self.WHO, hx(I["life1"]["pass"]))
        for names, tag in ((["root"], "gone"), (["spawn"], "gone"), (["root", "edited"], "edited")):
            with self.assertRaises(verify.ChainError) as cm:
                verify.verify_chain(fixture_fetch(names), claim=cl)
            self.assertEqual(cm.exception.tag, tag)
        with self.assertRaises(verify.ChainError) as cm:                  # another account's copy of the text
            verify.verify_chain(fixture_fetch(["root", "foreign"]), tip=2000000000000000444)
        self.assertEqual(cm.exception.tag, "author")
        with self.assertRaises(verify.ChainError) as cm:
            verify.verify_chain(lambda pid: ("junk", "empty-object"), tip=5)
        self.assertEqual(cm.exception.tag, "empty-object")
        with self.assertRaises(verify.ChainError) as cm:
            verify.verify_chain(lambda pid: ("retry", "status-429"), tip=5)
        self.assertEqual(cm.exception.tag, "retry")
        with self.assertRaises(verify.ChainError) as cm:
            verify.verify_chain(fixture_fetch([]))
        self.assertEqual(cm.exception.tag, "bad-id")

    def test_walk_has_no_loose_key(self):
        s = [x for x in V["walk"] if x["name"] == "truncated-claim-walk-ok-but-unsettled"][0]
        r = verify.walk(claim(s["claim"]), [post(q) for q in s["posts_tip_first"]], mnemonym.nym_of)
        self.assertEqual(r[0], "ok")
        self.assertEqual(r[1]["replies"], 1)
        self.assertNotIn("loose", r[1])


if __name__ == "__main__":
    unittest.main()
