"""keys.py, noun.py, obphon.py, mnemonym.py: seeds, rings, feeds, literals (SPEC 4.1; vectors `identity`)."""
import hashlib
import os
import tempfile
import unittest

from xgw import codec, keys, mnemonym, noun as N, obphon, paths

from .support import V, hx, mode

I = V["identity"]
WHO = hx(I["who_hex"])


def label_seed(label):
    return int.from_bytes(hashlib.sha256(label.encode()).digest(), "little")


class Seeds(unittest.TestCase):
    def test_seeds_from_labels(self):
        self.assertEqual(label_seed("xgw-vector-sgn-0"), hx(I["sgn_seed"]))
        self.assertEqual(label_seed("xgw-vector-cry-1"), hx(I["life1"]["cry_seed"]))
        self.assertEqual(label_seed("xgw-vector-cry-3"), hx(I["life3"]["cry_seed"]))

    def test_public_keys(self):
        self.assertEqual(keys.seed_pub(hx(I["sgn_seed"])), hx(I["ugn"]))
        self.assertEqual(keys.seed_pub(hx(I["life1"]["cry_seed"])), hx(I["life1"]["cry"]))
        self.assertEqual(keys.seed_pub(hx(I["life3"]["cry_seed"])), hx(I["life3"]["cry"]))
        s = keys.luck_scalar(hx(I["sgn_seed"]))
        self.assertEqual((s % 8, s >> 254), (0, 1))                     # clamped as in RFC 8032


class Rings(unittest.TestCase):
    def test_ring_and_pass(self):
        dat = hx(I["dat"])
        for life in ("life1", "life3"):
            d = I[life]
            ring = keys.make_ring(hx(I["sgn_seed"]), hx(d["cry_seed"]), dat, int(d["tip"]))
            self.assertEqual(ring, hx(d["ring"]))
            self.assertEqual(keys.ring_to_pass(ring), hx(d["pass"]))
            self.assertEqual(keys.ring_parts(ring), (hx(I["sgn_seed"]), hx(d["cry_seed"]), dat, int(d["tip"])))

    def test_ring_with_xtr(self):
        dat = hx(I["dat"])
        l1 = I["life1"]
        bare = keys.make_ring(hx(I["sgn_seed"]), hx(l1["cry_seed"]), dat)
        self.assertEqual(keys.ring_parts(bare)[3], 0)
        self.assertEqual(keys.ring_with_xtr(bare, int(l1["tip"])), hx(l1["ring"]))
        self.assertEqual(keys.ring_with_xtr(hx(l1["ring"]), 0), bare)       # replaces, never appends
        sp = codec.split_pass(keys.ring_to_pass(bare))
        self.assertEqual(codec.fig(sp[0], sp[2]), WHO)                      # the name does not depend on xtr

    def test_breach_ring_keeps_the_name(self):
        l1, l3 = I["life1"], I["life3"]
        ring3 = keys.breach_ring(hx(l1["ring"]), hx(l3["cry_seed"]), int(l3["tip"]))
        self.assertEqual(ring3, hx(l3["ring"]))
        sp = codec.split_pass(keys.ring_to_pass(ring3))
        self.assertEqual(codec.fig(sp[0], sp[2]), WHO)
        self.assertEqual(sp[0], hx(I["ugn"]))
        self.assertNotEqual(sp[1], hx(l1["cry"]))

    def test_bad_ring(self):
        with self.assertRaises(ValueError):
            keys.ring_parts(hx(I["life1"]["pass"]))                       # a pass is not a ring
        with self.assertRaises(ValueError):
            keys.ring_to_pass(5)


class Feeds(unittest.TestCase):
    def test_feeds(self):
        for life in ("life1", "life3"):
            d = I[life]
            ring = hx(d["ring"])
            feed = keys.make_feed(WHO, int(d["feed_rift"]), int(d["feed_life"]), ring)
            self.assertEqual(feed, d["feed"])
            noun = N.cue(keys.uw_dec(d["feed"]))
            self.assertEqual(noun, ((2, 0), (WHO, (int(d["feed_rift"]), ((int(d["feed_life"]), ring), 0)))))
        self.assertEqual((I["life1"]["feed_life"], I["life1"]["feed_rift"]), (1, 0))
        self.assertEqual((I["life3"]["feed_life"], I["life3"]["feed_rift"]), (3, 1))

    def test_uw(self):
        for v in (0, 1, 63, 64, 2 ** 30 - 1, 2 ** 30, hx(I["life1"]["ring"])):
            self.assertEqual(keys.uw_dec(keys.uw_enc(v)), v)
        self.assertEqual(keys.uw_enc(0), "0w0")
        self.assertEqual(keys.uw_enc(64), "0w10")
        self.assertEqual(keys.uw_enc(2 ** 30), "0w1.00000")
        for bad in ("", "0x12", "0w1!2"):
            with self.assertRaises(ValueError):
                keys.uw_dec(bad)

    def test_hoon_literals(self):
        self.assertEqual(keys.hoon_ud(2127343225924902936), "2.127.343.225.924.902.936")
        self.assertEqual(keys.hoon_ud(20), "20")
        self.assertEqual(keys.hoon_ux(0x518de38), "0x518.de38")
        self.assertEqual(keys.hoon_ux(0), "0x0")
        self.assertEqual(keys.hoon_ux(0x10000), "0x1.0000")


class Files(unittest.TestCase):
    def test_ring_file_is_private(self):
        d = tempfile.mkdtemp(prefix="xgw-test-")
        try:
            p = os.path.join(d, "ring.uw")
            keys.write_ring(p, hx(I["life1"]["ring"]))
            self.assertEqual(mode(p), 0o600)
            self.assertEqual(keys.read_ring(p), hx(I["life1"]["ring"]))
            keys.write_ring(p, hx(I["life3"]["ring"]))                   # overwrite keeps the mode
            self.assertEqual(mode(p), 0o600)
            self.assertEqual(os.listdir(d), ["ring.uw"])                # no temp file left behind
        finally:
            import shutil
            shutil.rmtree(d)

    def test_home_is_never_inside_the_repo(self):
        old = os.environ.get("XGW_HOME")
        os.environ["XGW_HOME"] = os.path.join(str(paths.REPO), ".xgw")
        try:
            with self.assertRaises(paths.XgwError) as cm:
                paths.home()
            self.assertEqual(cm.exception.code, 2)
        finally:
            if old is None:
                del os.environ["XGW_HOME"]
            else:
                os.environ["XGW_HOME"] = old


class Nouns(unittest.TestCase):
    def test_jam_cue(self):
        self.assertEqual(N.jam(0), b"\x02")                              # the lamp stub's whole answer
        self.assertEqual(N.jam(1), b"\x0c")
        self.assertEqual(N.jam((0, 0)), b"\x29")
        self.assertEqual(int.from_bytes(N.jam((1, 1)), "little"), 817)
        cases = [0, 7, 2 ** 64, (1, 2), ((1, 2), (1, 2)), (2 ** 70, (2 ** 70, ((5, 5), (5, 5)))),
                 N.nlist([N.tas("a"), N.tas("bc"), (N.tas("leaf"), N.nlist(b"hi"))])]
        for n in cases:
            self.assertEqual(N.cue(N.jam(n)), n)
            self.assertEqual(N.cue(int.from_bytes(N.jam(n), "little")), n)
        for bad in (b"", b"\x00", b"\x01", b"\x07"):
            with self.assertRaises(ValueError):
                N.cue(bad)

    def test_newt_and_text(self):
        f = N.newt_encode((1, 2))
        self.assertEqual(f[0], 0)
        self.assertEqual(int.from_bytes(f[1:5], "little"), len(f) - 5)
        self.assertEqual(N.from_cord(N.cord("héllo")), "héllo")
        self.assertEqual(N.text_of(N.nlist(b"tape")), "tape")
        self.assertEqual(list(N.list_iter(N.path("a", "b"))), [N.tas("a"), N.tas("b")])


class Names(unittest.TestCase):
    def test_patp(self):
        for s, n in (("~zod", 0), ("~daplyd", 0x42cd), ("~sampel-palnet", 1624961343), (I["who"], WHO)):
            self.assertEqual(obphon.patp_to_num(s), n)
            self.assertEqual(obphon.num_to_patp(n), s)
        with self.assertRaises(ValueError):
            obphon.patp_to_num("~notaship")

    def test_point_sponsor_strings(self):
        self.assertEqual(obphon.patp_to_num(V["identity"]["point_life3"]["sponsor"]), WHO)
        self.assertIsNone(V["identity"]["point_life1"]["sponsor"])

    def test_nym(self):
        self.assertEqual(mnemonym.nym_of(WHO), I["nym"])
        self.assertEqual(mnemonym.nym_of(0xb7512d2b60a16fdd23af26e4941a42cd),
                         ".polite.fatigued.curate.pursues.arcade.undone.gazelle.rewound.reword.massage.hereby.invade")
        self.assertIsNone(mnemonym.nym_of(0x42cd))                       # a star has no nym here
        self.assertIsNone(mnemonym.nym_of(1 << 128))
        self.assertEqual(len(mnemonym.words()), 2048)
        self.assertEqual(mnemonym.nym_of(1 << 64).count("."), 7)         # 5 leading zero words are dropped

    def test_tld_words(self):
        self.assertEqual(len(codec.TLD_WORDS), 22)
        self.assertTrue(set(codec.TLD_WORDS) <= set(mnemonym.words()))
        self.assertFalse(mnemonym.has_tld_word(I["nym"]))
        self.assertTrue(mnemonym.has_tld_word(".resides.design.infect"))
        self.assertFalse(mnemonym.has_tld_word(".designs.todays"))


if __name__ == "__main__":
    unittest.main()
