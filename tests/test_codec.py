"""codec.py against every codec section of vectors/vectors.json (CONTRACT 6.2)."""
import json
import os
import unittest

from xgw import codec, mnemonym, obphon

from .support import FIXTURES, V, hx

I = V["identity"]


class Constants(unittest.TestCase):
    def test_constants(self):
        c = V["constants"]
        self.assertEqual(chr(codec.DOM), c["dom"])
        self.assertEqual(codec.KELVIN, c["kelvin"])
        self.assertEqual(codec.MAX_ID, int(c["max_id"]))
        self.assertEqual(codec.MAX_ID, 2 ** 63 - 1)
        self.assertEqual(codec.MAX_EVENTS, c["max_events"])
        self.assertEqual(codec.MAX_PASS_BYTES, c["max_pass_bytes"])
        self.assertEqual(codec.MAX_TEXT, c["max_text_bytes"])
        self.assertEqual(codec.MAX_BODY, c["max_body_bytes"])
        self.assertEqual(codec.CANARY_ID, int(c["canary_id"]))
        self.assertEqual(codec.B62, c["b62_alphabet"])
        self.assertEqual(codec.TLD_WORDS, c["tld_words"])
        self.assertEqual(c["data_len"], {"no_fief": 88, "fief": 96})
        self.assertEqual((codec.FETCH_TIMEOUT, codec.UA, codec.REAL_BASE),
                         (30, "groundwire-x/1", "https://cdn.syndication.twimg.com"))

    def test_headline_values(self):
        self.assertEqual(codec.mat(codec.DOM), (13, 0x1e38))
        self.assertEqual(codec.make_dat(1, 20), 0x518de38)
        self.assertEqual(codec.make_dat(1, 1234567890123456789), 0x112210f47de98115ec0de38)
        self.assertEqual(codec.make_dat(1, 2 ** 63 - 1), 0x7ffffffffffffffffc0de38)
        self.assertEqual(codec.b62_encode(62, 88), "0" * 86 + "10")


class Dat(unittest.TestCase):
    def test_dat(self):
        self.assertEqual(len(V["dat"]), 5)
        for e in V["dat"]:
            with self.subTest(id=e["id"]):
                dat = hx(e["dat"])
                self.assertEqual(codec.make_dat(1, int(e["id"])), dat)
                self.assertEqual(dat.bit_length(), e["bits"])
                self.assertEqual(codec.parse_dat(dat), (1, int(e["id"])))

    def test_dat_reject(self):
        self.assertEqual(len(V["dat_reject"]), 10)
        for e in V["dat_reject"]:
            with self.subTest(name=e["name"]):
                self.assertIsNone(codec.parse_dat(hx(e["dat"])))

    def test_dat_foreign_kelvin(self):
        e = V["dat_foreign_kelvin"]
        self.assertEqual(codec.parse_dat(hx(e["dat"])), (e["kelvin"], int(e["id"])))
        self.assertEqual(codec.make_dat(e["kelvin"], int(e["id"])), hx(e["dat"]))


class Base62(unittest.TestCase):
    def test_base62(self):
        self.assertEqual(len(V["base62"]), 10)
        for e in V["base62"]:
            with self.subTest(text=e["text"][-12:]):
                self.assertEqual(codec.b62_encode(hx(e["value"]), e["length"]), e["text"])
                self.assertEqual(codec.b62_decode(e["text"]), hx(e["value"]))

    def test_edges(self):
        self.assertIsNone(codec.b62_decode(""))
        self.assertIsNone(codec.b62_decode("0" * 97))
        self.assertIsNone(codec.b62_decode("ab-c"))
        with self.assertRaises(ValueError):
            codec.b62_encode(62 ** 88, 88)

    def test_data(self):
        self.assertEqual(len(V["data"]), 4)
        for e in V["data"]:
            with self.subTest(name=e["name"]):
                fief = None if e["fief"] is None else (e["fief"]["ip_num"] if isinstance(e["fief"]["ip_num"], int)
                                                       else hx(e["fief"]["ip_num"]), e["fief"]["port"])
                self.assertEqual(codec.en_data(hx(e["ugn"]), hx(e["cry"]), fief), e["text"])
                self.assertEqual(codec.de_data(e["text"]), (hx(e["ugn"]), hx(e["cry"]), fief))
                self.assertEqual(len(e["text"]), 96 if fief else 88)

    def test_data_reject(self):
        self.assertEqual(len(V["data_reject"]), 13)
        for e in V["data_reject"]:
            with self.subTest(name=e["name"]):
                self.assertIsNone(codec.de_data(e["text"]))


class Text(unittest.TestCase):
    def test_parse_id(self):
        self.assertEqual(len(V["parse_id"]), 14)
        for e in V["parse_id"]:
            with self.subTest(text=e["text"]):
                self.assertEqual(codec.parse_id(e["text"]), None if e["expect"] is None else int(e["expect"]))

    def test_tokens(self):
        self.assertEqual(len(V["tokens"]), 10)
        for e in V["tokens"]:
            with self.subTest(text=e["text"]):
                self.assertEqual(codec.tokens(e["text"]), e["expect"])

    def test_has_groundwire(self):
        self.assertEqual(len(V["has_groundwire"]), 7)
        for e in V["has_groundwire"]:
            with self.subTest(text=e["text"][:40]):
                self.assertEqual(codec.has_groundwire(e["text"]), e["expect"])

    def test_event_text_round_trip(self):
        l1, l3 = I["life1"], I["life3"]
        text = codec.event_text("spawn", I["nym"], l1["data"])
        self.assertEqual(text, l1["spawn_text"])
        self.assertEqual(len(text), 193)
        self.assertEqual(int(l1["spawn_text_len"]), 193)
        ev = codec.parse_event(text)
        self.assertEqual(ev, dict(op="spawn", nym=I["nym"], ugn=hx(I["ugn"]), cry=hx(l1["cry"]), fief=None))
        self.assertEqual(codec.parse_event(l3["rekey_text"])["op"], "rekey")
        br = codec.parse_event(l3["breach_text"])
        self.assertEqual((br["op"], br["cry"], br["fief"]), ("breach", hx(l3["cry"]), (0xcb007107, 31337)))
        self.assertIsNone(codec.parse_event(text + " extra"))
        self.assertIsNone(codec.parse_event(text.replace("%spawn", "%Spawn")))


class Curve(unittest.TestCase):
    def test_on_curve_and_fig(self):
        self.assertEqual(len(V["on_curve"]), 18)
        dat = hx(I["dat"])
        for e in V["on_curve"]:
            with self.subTest(name=e["name"]):
                ugn = hx(e["ugn"])
                self.assertEqual(codec.on_curve(ugn), e["on_curve"])
                self.assertEqual(codec.fig(ugn, dat), None if e["fig"] is None else hx(e["fig"]))


class Identity(unittest.TestCase):
    def test_name(self):
        dat = hx(I["dat"])
        self.assertEqual(codec.make_dat(1, int(I["root_id"])), dat)
        who = codec.fig(hx(I["ugn"]), dat)
        self.assertEqual(who, hx(I["who_hex"]))
        self.assertEqual(obphon.num_to_patp(who), I["who"])
        self.assertEqual(obphon.patp_to_num(I["who"]), who)
        self.assertTrue(codec.star_ok(who))
        self.assertEqual(mnemonym.nym_of(who), I["nym"])

    def test_pass(self):
        dat = hx(I["dat"])
        for life in ("life1", "life3"):
            d = I[life]
            pas = hx(d["pass"])
            self.assertEqual(codec.make_pass(hx(I["ugn"]), hx(d["cry"]), dat, int(d["tip"])), pas)
            self.assertEqual(codec.split_pass(pas), (hx(I["ugn"]), hx(d["cry"]), dat, int(d["tip"])))
            self.assertEqual((pas.bit_length() + 7) // 8, int(d["pass_bytes"]))
        self.assertIsNone(codec.split_pass(hx(I["life1"]["pass"]) + 1))               # 'd', not 'c'
        self.assertIsNone(codec.split_pass(hx(I["life1"]["pass"]) | (1 << 720)))      # over 88 bytes

    def test_data_strings(self):
        l1 = I["life1"]
        self.assertEqual(codec.en_data(hx(I["ugn"]), hx(l1["cry"])), l1["data"])
        self.assertEqual(codec.en_data(hx(I["ugn"]), hx(l1["cry"]), (0xcb007107, 31337)), l1["data_with_fief"])

    def test_star_ok(self):
        who = hx(I["who_hex"])
        self.assertFalse(codec.star_ok(who & ~0xffff | 0xff))       # a galaxy as numeric sponsor
        self.assertFalse(codec.star_ok(0x1234))                     # not a comet
        self.assertFalse(codec.star_ok(who | (1 << 130)))

    def test_fief_ok(self):
        ok = codec.fief_ok
        self.assertTrue(ok(0xcb007107, 31337))
        self.assertTrue(ok(0x0a000001, 1))                          # private ranges are allowed
        self.assertFalse(ok(0xcb007107, 0))
        self.assertFalse(ok(0xcb007107, 65536))
        self.assertFalse(ok(0x00000001, 5))
        self.assertFalse(ok(0xe0000001, 5))
        self.assertFalse(ok(0x7f000001, 5))
        self.assertTrue(ok(0x7f000001, 5, test=True))


class Fixtures(unittest.TestCase):
    def test_files_match_vectors(self):
        names = sorted(n[:-5] for n in os.listdir(FIXTURES) if n.endswith(".json"))
        self.assertEqual(names, sorted(V["fixtures"]))
        self.assertEqual(len(names), 9)
        for n in names:
            with open(os.path.join(FIXTURES, n + ".json"), "rb") as fh:
                raw = fh.read()
            self.assertNotIn(b"\n", raw)                              # one line, as desk/fix/*.txt needs
            self.assertEqual(json.loads(raw), V["fixtures"][n])


class Generator(unittest.TestCase):
    def test_the_twin_regenerates_the_vectors_byte_for_byte(self):
        """tools/gen_vectors.py builds every vector from tools/xgw; the files on disk must be its output."""
        import subprocess
        import sys
        from .support import REPO
        r = subprocess.run([sys.executable, os.path.join(REPO, "tools", "gen_vectors.py")], capture_output=True,
                           text=True, timeout=120)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("10 files match (71 walk scenarios, 74 fetch cases)", r.stdout)


if __name__ == "__main__":
    unittest.main()
