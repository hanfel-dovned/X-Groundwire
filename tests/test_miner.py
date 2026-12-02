"""miner.py: the pure-Python miner, the comet_miner wrapper and its guards, and the kernel's name check."""
import os
import shutil
import stat
import sys
import tempfile
import unittest

from xgw import cli, codec, keys, miner, mnemonym, obphon
from xgw.paths import XgwError

from .support import V, find_eval, hx, test_identity, TEST_SEEDS

I = V["identity"]
DAT = hx(I["dat"])
EVAL = find_eval()


def write_script(d, name, body):
    p = os.path.join(d, name)
    with open(p, "w") as fh:
        fh.write("#!%s\n%s" % (sys.executable, body))
    os.chmod(p, 0o755)
    return p


class PythonMiner(unittest.TestCase):
    def test_any_star_ring_is_well_formed(self):
        ring, who, tries = miner.mine_python(DAT, None, 30)
        sgn, cry_seed, dat, xtr = keys.ring_parts(ring)
        self.assertEqual((dat, xtr), (DAT, 0))                           # no xtr before the %spawn reply exists
        self.assertNotEqual(sgn, cry_seed)
        sp = codec.split_pass(keys.ring_to_pass(ring))
        self.assertTrue(codec.on_curve(sp[0]))
        self.assertEqual(codec.fig(sp[0], DAT), who)
        self.assertTrue(codec.star_ok(who))
        self.assertFalse(mnemonym.has_tld_word(mnemonym.nym_of(who)))
        self.assertGreaterEqual(tries, 1)

    def test_two_runs_differ(self):
        a = miner.mine_python(DAT, None, 30)
        b = miner.mine_python(DAT, None, 30)
        self.assertNotEqual(a[0], b[0])

    def test_budget_runs_out(self):
        self.assertIsNone(miner.mine_python(DAT, 0x0001, 0.3))           # a galaxy "star" can never be star_ok
        self.assertIsNone(miner.mine_python(DAT, 0x0001, 0.5, workers=2))

    def test_child_workers(self):
        r = miner.mine_python(DAT, None, 30, workers=2)
        self.assertIsNotNone(r)
        sp = codec.split_pass(keys.ring_to_pass(r[0]))
        self.assertEqual(codec.fig(sp[0], DAT), r[1])

    def test_premined_test_identities_are_under_the_star(self):
        for root in TEST_SEEDS:
            ring, who, nym, ugn, cry = test_identity(root)
            self.assertEqual(who & 0xffff, miner.STAR)
            self.assertTrue(codec.star_ok(who))
            self.assertFalse(mnemonym.has_tld_word(nym))
        self.assertEqual(obphon.num_to_patp(miner.STAR), "~daplyd")

    @unittest.skipUnless(os.environ.get("XGW_SLOW"), "set XGW_SLOW=1 to mine a real name under ~daplyd (~1 min)")
    def test_real_star(self):
        r = miner.mine_python(DAT, miner.STAR, 600, workers=min(4, os.cpu_count() or 1))
        self.assertIsNotNone(r)
        self.assertEqual(r[1] & 0xffff, miner.STAR)

    @unittest.skipUnless(EVAL, "no urbit / gw-vere binary found (set XGW_EVAL)")
    def test_kernel_accepts_a_python_mined_name(self):
        ring, who, _ = miner.mine_python(DAT, None, 30)
        self.assertEqual(miner.kernel_name(EVAL, keys.ring_to_pass(ring)), who)
        self.assertEqual(miner.kernel_name(EVAL, hx(I["life1"]["pass"])), hx(I["who_hex"]))
        self.assertEqual(miner.kernel_name(EVAL, hx(I["life3"]["pass"])), hx(I["who_hex"]))

    @unittest.skipUnless(EVAL, "no urbit / gw-vere binary found (set XGW_EVAL)")
    def test_tweak_expression_is_the_dat(self):
        import re
        import subprocess
        for pid in (20, 2127343225924902936, 2 ** 63 - 1):
            out = subprocess.run([EVAL, "eval"], input=("`@`%s\n" % miner.tweak_expr(pid)).encode(),
                                 capture_output=True, timeout=120).stdout.decode()
            nums = re.findall(r"^(?:\x1b\[[0-9;]*m)?([0-9.]+)(?:\x1b\[[0-9;]*m)?\r?$", out, re.M)
            self.assertEqual(int(nums[-1].replace(".", "")), codec.make_dat(1, pid))


class BinaryMiner(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.mkdtemp(prefix="xgw-test-")
        self.ring, self.who, _, _, _ = test_identity(2000000000000000000)

    def tearDown(self):
        shutil.rmtree(self.d)

    def test_tweak_expr_only_from_a_valid_int(self):
        self.assertEqual(miner.tweak_expr(2127343225924902936),
                         "(can 0 (mat %x) (mat 1) (mat 2.127.343.225.924.902.936) ~)")
        for bad in (0, -1, 2 ** 63, "20", "20) ~) (foo", 2.0, True, None):
            with self.assertRaises(ValueError):
                miner.tweak_expr(bad)

    def fake_miner(self, comet, code=0, extra=""):
        body = ("import sys\nsys.stderr.write('argv ' + ' '.join(sys.argv[1:]) + chr(10))\n"
                "print('tries: 93.395')\nprint('seed: 0wSEEDSEEDSEEDSEEDSEEDSEEDSEEDSEEDSEED')\n"
                "print('ring: %s')\nprint('feed: 0wFEEDFEEDFEEDFEEDFEEDFEEDFEEDFEEDFEED')\nprint('comet: %s')\n%s"
                "sys.exit(%d)\n" % (keys.uw_enc(self.ring), comet, extra, code))
        return write_script(self.d, "comet_miner", body)

    def test_parses_and_never_echoes(self):
        path = self.fake_miner(obphon.num_to_patp(self.who))
        ring, who, tries = miner.mine_binary(path, 2000000000000000000, miner.STAR, timeout=30)
        self.assertEqual((ring, who, tries), (self.ring, self.who, 93395))

    def test_failure_message_has_no_key_material(self):
        path = self.fake_miner(obphon.num_to_patp(self.who), code=3,
                               extra="print('bail: ring was 0w' + 'A' * 60)\n")
        with self.assertRaises(XgwError) as cm:
            miner.mine_binary(path, 2000000000000000000, miner.STAR, timeout=30)
        msg = cm.exception.error
        for secret in (keys.uw_enc(self.ring), "SEEDSEED", "FEEDFEED", "A" * 40):
            self.assertNotIn(secret, msg)
        self.assertIn("exit 3", msg)

    def test_scrub(self):
        text = "tries: 5\nseed: 0wabc\n ring: 0wdef\nFEED: 0wghi\ncomet: ~zod\nnote 0w%s end" % ("Z" * 30)
        out = miner.scrub(text)
        self.assertEqual(out.splitlines(), ["tries: 5", "comet: ~zod", "note <redacted> end"])

    def test_wrong_name_guard(self):
        """The pinned comet_miner has a bug that makes about 1 name in 256 wrong: the ring must be believed,
        never the `comet:` line."""
        path = self.fake_miner("~zod")
        ring, who, _ = miner.mine_binary(path, 2000000000000000000, miner.STAR, timeout=30)
        self.assertEqual(who, 0)
        dat = codec.make_dat(1, 2000000000000000000)
        with self.assertRaises(cli._Remine):
            cli._check_mined(ring, who, dat, "/nonexistent")
        with self.assertRaises(cli._Remine):                              # a ring mined for another root
            cli._check_mined(self.ring, self.who, codec.make_dat(1, 5), "/nonexistent")

    def test_missing_binary(self):
        with self.assertRaises(XgwError):
            miner.mine_binary(os.path.join(self.d, "nope"), 20, miner.STAR, timeout=5)


class KernelName(unittest.TestCase):
    def test_no_answer_is_an_error(self):
        d = tempfile.mkdtemp(prefix="xgw-test-")
        try:
            silent = write_script(d, "gw-vere", "print('eval: bail: %exit')\n")
            with self.assertRaises(XgwError):
                miner.kernel_name(silent, hx(I["life1"]["pass"]))
            with self.assertRaises(XgwError):
                miner.kernel_name(os.path.join(d, "missing"), hx(I["life1"]["pass"]))
        finally:
            shutil.rmtree(d)


if __name__ == "__main__":
    unittest.main()
