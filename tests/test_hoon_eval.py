"""Tier 0: the Hoon libraries against the same vectors, under `urbit eval` (tools/evalcheck.py).

Skips, with a message, when no `urbit` / `gw-vere` binary is found (set XGW_EVAL to one)."""
import importlib.util
import os
import unittest

from xgw import mnemonym, verify

from .support import REPO, V, find_eval, hx
from .test_verify import claim, post

EVAL = find_eval()
_spec = importlib.util.spec_from_file_location("xgw_evalcheck", os.path.join(REPO, "tools", "evalcheck.py"))
evalcheck = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(evalcheck)
HAVE_DESK = all(os.path.exists(os.path.join(REPO, p)) for p in evalcheck.LIBS + [evalcheck.MNE, evalcheck.WORDS])


class Bundle(unittest.TestCase):
    @unittest.skipUnless(HAVE_DESK, "the desk libraries are not in the tree yet")
    def test_bundle_has_no_imports(self):
        b = evalcheck.bundle()
        for line in b.split("\n"):
            self.assertNotRegex(line, r"^/[-+=*] ")
        self.assertIn("english=(list @t)", b)
        self.assertEqual(len(evalcheck.vector_checks(V)), 270)

    def test_literals(self):
        self.assertEqual(evalcheck.ux("0x518de38"), "0x518.de38")
        self.assertEqual(evalcheck.ud("2000000000000000111"), "2.000.000.000.000.000.111")
        self.assertEqual(evalcheck.cord(""), "''")
        self.assertEqual(evalcheck.cord("ab"), "`@t`0x6261")
        self.assertEqual(evalcheck.unit(None), "~")


@unittest.skipUnless(EVAL and HAVE_DESK, "no urbit / gw-vere binary found (set XGW_EVAL); Hoon vectors not run")
class HoonVectors(unittest.TestCase):
    def test_every_vector_under_eval(self):
        total, failed, tail = evalcheck.run_vectors(EVAL)
        self.assertEqual(failed, [], tail)
        self.assertEqual(total, 270)

    def test_check_chain_agrees_and_has_teeth(self):
        by = {s["name"]: s for s in V["walk"]}
        s = by["life3-claim-ok"]
        posts = [post(q) for q in s["posts_tip_first"]]
        r = verify.walk(claim(s["claim"]), posts, mnemonym.nym_of)
        self.assertEqual(r[0], "ok")
        self.assertIs(evalcheck.check_chain(claim(s["claim"]), posts, False, r[1], EVAL), True)
        wrong = dict(r[1], life=r[1]["life"] + 1)
        self.assertIs(evalcheck.check_chain(claim(s["claim"]), posts, False, wrong, EVAL), False)
        s = by["edited-spawn"]                                             # Hoon says flaw: never "agree"
        posts2 = [post(q) for q in s["posts_tip_first"]]
        self.assertIs(evalcheck.check_chain(claim(s["claim"]), posts2, False, r[1], EVAL), False)

    def test_no_binary_is_none(self):
        self.assertIsNone(evalcheck.check_chain(None, [], False, {}, binary="/nonexistent/urbit"))


def all_strands():
    """Every strand text the tooling can send to a ship, captured from the real builders."""
    from unittest import mock as um
    from xgw import connsock, noun as N, ship as shipmod
    sent = []

    def record(self, body):
        sent.append(body)
        return N.cord("{}")

    class Idn:
        pier = "."
    with um.patch.object(connsock.ConnSock, "khan_eval", record), \
            um.patch.object(connsock.ConnSock, "alive", lambda self: True):
        sh = shipmod.Ship(Idn())
        sh.answers()
        sh.our()
        sh.zuse()
        try:
            sh.desks()
        except ValueError:
            pass
        sh.aeon("x")
        sh.agent_running("x")
        sh.poke("hood", "kiln-merge", "!>([%x our %base [%da now] %init])")
        sh.poke("hood", "kiln-mount", "!>([(en-beam [[our %x [%da now]] /]) %x])")
        sh.poke("hood", "kiln-commit", "!>([%x %.n])")
        sh.poke("hood", "kiln-install", "!>([%x our %x])")
        who = V["identity"]["who"]
        for noun in ("[%add 2.000.000.000.000.000.111 |]", "[%add 20 &]", "[%recheck " + who + "]",
                     "[%accept " + who + "]", "[%forget " + who + "]", "[%strict &]", "[%strict |]",
                     "[%api-base 'http://127.0.0.1:8787']"):
            sh.poke_x(noun)
        sh.scry_loob("registered")
        from xgw import cli, keys
        for path in ("state", "own", cli._peer_path(who), "add/(scot %%ud %s)" % keys.hoon_ud(2000000000000000111)):
            sh.scry_json(path)
        sh.code()
        sh.hi(who, 60)
    return sent


@unittest.skipUnless(EVAL, "no urbit / gw-vere binary found (set XGW_EVAL); strand syntax not checked")
class Strands(unittest.TestCase):
    def test_every_strand_parses_as_hoon(self):
        """Syntax only (`ream`): the strand library is not in the eval subject, so nothing is type-checked."""
        strands = all_strands()
        self.assertGreaterEqual(len(strands), 24)
        expr = ("=/  srcs=(list @t)\n  :~  " + "\n      ".join(evalcheck.cord(s) for s in strands) + "\n  ==\n"
                "(turn srcs |=(t=@t ?:(-:(mule |.((ream t))) %ok %bad)))\n")
        out = evalcheck.run_eval(EVAL, expr, 300)
        tail = out[out.rindex("~["):]
        self.assertNotIn("%bad", tail)
        self.assertEqual(tail.count("%ok"), len(strands), tail)

    def test_every_strand_compiles_against_the_release_strand_library(self):
        """Type-check: each strand is compiled (`slap`) in the subject khan-eval gives it, [strandio spider
        ..zuse], built from the release kernel's own files.  Needs a sibling `urbit` checkout that has
        origin/gw/release; skips otherwise.  It does not run a strand, and a poke's vase is opaque to it."""
        import re
        import subprocess
        files = {}
        for name, rel in (("spider", "sur/spider.hoon"), ("strandio", "lib/strandio.hoon"), ("strand", "lib/strand.hoon")):
            try:
                r = subprocess.run(["git", "-C", os.path.join(os.path.dirname(REPO), "urbit"), "show",
                                    "origin/gw/release:pkg/base-dev/" + rel], capture_output=True, timeout=60)
            except (OSError, subprocess.TimeoutExpired):
                self.skipTest("no git")
            if r.returncode != 0 or not r.stdout.strip():
                self.skipTest("no sibling urbit checkout with origin/gw/release")
            files[name] = "\n".join(l for l in r.stdout.decode().split("\n") if not re.match(r"^/[-+=*] ", l))
        self.assertEqual(files["strand"].strip(), "rand")                # lib/strand is the kernel's +rand
        strands = all_strands()
        controls = ["=/  m  (strand ,vase)\n^-  form:m\n(pure:m !>((no-such-arm 1)))\n",
                    "=/  m  (strand ,vase)\n^-  form:m\n;<  ~  bind:m  (poke-our %hood)\n(pure:m !>('ok'))\n"]
        expr = ("=/  libstrand  rand\n=/  spider\n" + files["spider"] + "\n=/  strandio\n" + files["strandio"]
                + "\n=/  sut=vase  (slop !>(strandio) (slop !>(spider) !>(..zuse)))\n"
                "=/  srcs=(list @t)\n  :~  " + "\n      ".join(evalcheck.cord(x) for x in strands + controls)
                + "\n  ==\n(turn srcs |=(t=@t ?:(-:(mule |.((slap sut (ream t)))) %ok %bad)))\n")
        out = evalcheck.run_eval(EVAL, expr, 600)
        got = out[out.rindex("~["):].replace("~[", "").replace("]", "").split()
        self.assertEqual(got, ["%ok"] * len(strands) + ["%bad"] * len(controls))

    def test_ream_check_has_teeth(self):
        out = evalcheck.run_eval(EVAL, "(turn `(list @t)`~['(add 1 2)' '(add 1'] "
                                       "|=(t=@t ?:(-:(mule |.((ream t))) %ok %bad)))\n", 120)
        self.assertEqual("".join(out[out.rindex("~["):].split()), "~[%ok%bad]")


if __name__ == "__main__":
    unittest.main()
