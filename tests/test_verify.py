"""verify.py: every walk scenario and fork vector of vectors.json, and verify_chain as the tooling runs it."""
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
        self.assertEqual(len(V["walk"]), 90)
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
                                                        "replies", "until", "created"]))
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
                    self.assertEqual((p["replies"], p["until"], p["created"]), (e["replies"], e["until"], e["created"]))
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


class Replies(unittest.TestCase):
    """Anyone on X can reply to any post: the reply counts decide nothing."""

    def test_every_scenario_ends_the_same_whatever_the_reply_counts(self):
        n_ok = 0
        for s in V["walk"]:
            with self.subTest(name=s["name"]):
                posts = [post(q) for q in s["posts_tip_first"]]
                want = verify.walk(claim(s["claim"]), posts, mnemonym.nym_of, s["test_mode"])
                for count in (0, 1, 4242, 9999999999):
                    got = verify.walk(claim(s["claim"]), [dict(q, replies=count) for q in posts], mnemonym.nym_of,
                                      s["test_mode"])
                    if want[0] != "ok":
                        self.assertEqual(got, want)
                    else:
                        n_ok += 1
                        self.assertEqual(got[0], "ok")
                        self.assertEqual(got[1]["replies"], count)       # kept, as information
                        self.assertEqual(dict(got[1], replies=want[1]["replies"]), want[1])
        self.assertGreater(n_ok, 40)

    def test_the_removed_helpers_are_gone(self):
        self.assertFalse(hasattr(verify, "settled"))
        import inspect
        self.assertEqual(sorted(inspect.signature(verify.verify_chain).parameters),
                         ["claim", "fetch", "nym_of", "test", "tip"])


class Fork(unittest.TestCase):
    """SPEC 7.1: how a shown event chain stands to the pinned one."""
    MIRROR = {"same": "same", "ahead": "behind", "behind": "ahead", "win": "lose", "lose": "win"}

    def test_all_vectors(self):
        self.assertEqual(len(V["fork"]), 22)
        seen = set()
        for f in V["fork"]:
            with self.subTest(name=f["name"]):
                pin, shown = [int(i) for i in f["pin"]], [int(i) for i in f["shown"]]
                self.assertEqual(verify.relate(pin, shown), f["expect"])
                self.assertEqual(verify.relate(shown, pin), self.MIRROR[f["expect"]])
                self.assertEqual(verify.relate(pin, pin), "same")
                seen.add(f["expect"])
        self.assertEqual(seen, set(self.MIRROR))

    def test_the_four_cases(self):
        a, b, c = 100, 200, 300
        self.assertEqual(verify.relate([a, b], [a, b]), "same")                  # (a) identical: confirm
        self.assertEqual(verify.relate([a], [a, b]), "ahead")                    # (b) newer events: update
        self.assertEqual(verify.relate([a, b], [a]), "behind")                   # (c) a stale claim: ignore
        self.assertEqual(verify.relate([a, c], [a, b]), "win")                   # (d) the earlier reply wins ...
        self.assertEqual(verify.relate([a, b], [a, c]), "lose")                  #     ... and the later one loses

    def test_the_lower_id_wins_whatever_follows(self):
        tails = ([], [900], [1, 2, 3], [10 ** 18, 1])
        for x in tails:
            for y in tails:
                self.assertEqual(verify.relate([200] + x, [100] + y), "win")     # fork at event 1
                self.assertEqual(verify.relate([100] + x, [200] + y), "lose")
                self.assertEqual(verify.relate([50, 200] + x, [50, 100] + y), "win")     # at event 2
                self.assertEqual(verify.relate([50, 100] + x, [50, 200] + y), "lose")
        self.assertEqual(verify.relate([111, 222, 333], [55]), "win")            # the winner is shorter
        self.assertEqual(verify.relate([55], [111, 222, 333]), "lose")           # the loser is longer
        self.assertEqual(verify.relate([9], [10]), "lose")                       # numbers, not strings

    def test_fixture_branches_are_one_comet(self):
        """Two %spawn replies to one root with one signing key: both verify, both name the same comet."""
        who = hx(I["who_hex"])
        late = verify.verify_chain(fixture_fetch(["root", "spawn"]), tip=int(I["life1"]["tip"]))
        early = verify.verify_chain(fixture_fetch(["root", "spawn-early"]), tip=int(I["fork"]["tip"]))
        long = verify.verify_chain(fixture_fetch(["root", "spawn-replied", "rekey", "breach"]), tip=int(I["life3"]["tip"]))
        self.assertEqual((late["who"], early["who"], long["who"]), (who, who, who))
        self.assertEqual((early["pas"], early["chain"]), (hx(I["fork"]["pass"]), [int(I["fork"]["tip"])]))
        self.assertNotEqual(late["pas"], early["pas"])
        self.assertEqual(verify.relate(late["chain"], early["chain"]), "win")
        self.assertEqual(verify.relate(long["chain"], early["chain"]), "win")    # also against the life-3 chain
        self.assertEqual(verify.relate(early["chain"], late["chain"]), "lose")
        self.assertEqual(verify.relate(early["chain"], long["chain"]), "lose")
        self.assertEqual(verify.relate(late["chain"], long["chain"]), "ahead")   # control: no fork there
        with self.assertRaises(verify.ChainError) as cm:                         # another account's reply is no branch
            verify.verify_chain(fixture_fetch(["root", "foreign"]), tip=2000000000000000444)
        self.assertEqual(cm.exception.tag, "author")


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
        self.assertEqual((p["who"], p["life"], p["rift"], p["replies"]), (self.WHO, 1, 0, 0))
        self.assertNotIn("loose", p)
        self.assertEqual(p["created"], "2026-11-30T10:05:23.000Z")           # the ROOT post's created_at
        p2 = verify.verify_chain(fixture_fetch(["root", "spawn"]), tip=int(I["life1"]["tip"]))
        self.assertEqual((p2["who"], p2["pas"]), (self.WHO, hx(I["life1"]["pass"])))

    def test_a_tip_with_replies_verifies_like_any_other(self):
        bare = verify.verify_chain(fixture_fetch(["root", "spawn"]), claim=(self.WHO, hx(I["life1"]["pass"])))
        for kw in (dict(claim=(self.WHO, hx(I["life1"]["pass"]))), dict(tip=int(I["life1"]["tip"]))):
            p = verify.verify_chain(fixture_fetch(["root", "spawn-replied"]), **kw)
            self.assertEqual(p["replies"], 1)
            self.assertEqual(dict(p, replies=0), bare)
        for gone in ("strict", "accept"):                                     # the old switches are not arguments
            with self.assertRaises(TypeError):
                verify.verify_chain(fixture_fetch(["root", "spawn"]), tip=int(I["life1"]["tip"]), **{gone: True})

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
        s = [x for x in V["walk"] if x["name"] == "tip-with-replies-ok"][0]
        r = verify.walk(claim(s["claim"]), [post(q) for q in s["posts_tip_first"]], mnemonym.nym_of)
        self.assertEqual(r[0], "ok")
        self.assertEqual(r[1]["replies"], 1)
        self.assertNotIn("loose", r[1])


if __name__ == "__main__":
    unittest.main()
