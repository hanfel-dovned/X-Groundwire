"""Every xgw command, offline: a mock X (files + the mock server), a fake release (tests/fakevere.py as
gw-vere) and a throwaway XGW_HOME.  Checks exit codes, the XGW-RESULT line, the effect of each step, file
modes, and that no key material reaches any output."""
import hashlib
import io
import json
import os
import shutil
import socket
import tarfile
import tempfile
import threading
import time
import unittest
import warnings
from unittest import mock as um

from xgw import cli, codec, desk, gateway, keys, miner, mock, obphon, paths, release, state, xapi
from xgw import ship as shipmod
from xgw.connsock import ConnError, ConnSock, GoofError

from .support import (Home, TEST_SEEDS, V, fake_miner, find_eval, mode, slurp, test_identity)

ROOT_A, SPAWN_A, ROOT_B, SPAWN_B = (2000000000000000000, 2000000000000000111, 2000000000000000222,
                                    2000000000000000333)


def url(handle, pid):
    return "https://x.com/%s/status/%d" % (handle, pid)


class World:
    """A mock X directory (+ optional server), and the steps that bring identity A up."""

    def __init__(self, h):
        self.h = h
        self.x = os.path.join(h.dir, "x")
        os.makedirs(self.x)
        self.srv = None
        self.dist = os.path.join(h.dir, "dist")
        for rel in ("sys.kelvin", "desk.bill", "app/x.hoon", "lib/x-core.hoon", "mar/kelvin.hoon",
                    "mar/bill.hoon", "mar/hoon.hoon"):
            p = os.path.join(self.dist, rel)
            os.makedirs(os.path.dirname(p), exist_ok=True)
            with open(p, "w") as fh:
                fh.write("::  test desk file %s\n" % rel)
        self.patches = [um.patch.object(miner, "mine_python", fake_miner),
                        um.patch.object(desk, "ensure_dist", lambda: self.dist)]
        for p in self.patches:
            p.start()

    def close(self):
        for p in self.patches:
            p.stop()
        if os.path.isdir(os.path.join(self.h.home, "ids")):
            for name in os.listdir(os.path.join(self.h.home, "ids")):
                try:
                    idn = state.Identity(int(name)).load()
                    shipmod.stop(idn, 5)
                    if idn.get("stub"):
                        gateway.stop(idn.get("stub").get("pid"))
                except Exception:
                    pass
        if self.srv:
            self.srv.shutdown()
            self.srv.server_close()

    def serve(self):
        if self.srv is None:
            self.srv = mock.make_server(self.x, 0)
            threading.Thread(target=self.srv.serve_forever, daemon=True).start()
        return "http://127.0.0.1:%d" % self.srv.server_address[1]

    def mined(self):
        root = mock.post(self.x, 42, "alice", "groundwire")
        code, res, _ = self.h.run("begin", "--root-url", url("alice", root), "--mock-x", self.x)
        assert code == 3, res
        return root, res

    def attested(self):
        root, res = self.mined()
        reply = mock.post(self.x, 42, "alice", res["text"], reply_to=root)
        code, res2, _ = self.h.run("finalize", "--spawn-url", url("alice", reply))
        assert code == 0, res2
        return root, reply

    def up(self):
        root, reply = self.attested()
        code, res, _ = self.h.run("boot", "--http-port", free_port())
        assert code == 0, res
        code, res, _ = self.h.run("wait", "--wait", 40)
        assert code == 0, res
        return root, reply

    def installed(self):
        root, reply = self.up()
        code, res, _ = self.h.run("install-desk", "--api-base", self.serve(), "--wait", 40)
        assert code == 0, res
        return root, reply

    def peer_thread(self, replies=0):
        """Identity B's thread, written straight into the mock X."""
        _, _, nym, ugn, cry = test_identity(ROOT_B)
        root = mock.post(self.x, 43, "bob", "Groundwire")
        assert root == ROOT_B, root
        tip = mock.post(self.x, 43, "bob", codec.event_text("spawn", nym, codec.en_data(ugn, cry)), reply_to=root)
        if replies:
            mock.set_replies(self.x, tip, replies)
        return tip


def first_argv(d, tries=100):
    """The argv the fake runtime recorded for its first start (it writes the file as it comes up)."""
    path = os.path.join(d, "fake-argv.json")
    for _ in range(tries):
        if os.path.exists(path) and slurp(path).strip():
            break
        time.sleep(0.1)
    return json.loads(slurp(path).splitlines()[0])


def free_port():
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]
    s.close()
    return port


class Case(unittest.TestCase):
    env = {}

    def setUp(self):
        #  vere and the gateway stub are started DETACHED on purpose; Python warns when their handles go
        warnings.filterwarnings("ignore", category=ResourceWarning, message="subprocess .* is still running")
        self._home = Home(**self.env)
        self.h = self._home.__enter__()
        self.w = World(self.h)
        self.addCleanup(self._home.__exit__, None, None, None)
        self.addCleanup(self.w.close)

    def idn(self, root=ROOT_A):
        return state.Identity(root).load()

    def secrets(self, root=ROOT_A):
        """Every spelling of this identity's key material that must never appear outside secret/."""
        out = set()
        sec = os.path.join(self.h.id_dir(root), "secret")
        for name in os.listdir(sec):
            text = slurp(os.path.join(sec, name)).strip()
            out.add(text)
            out.add(text[2:42])
            try:
                ring = keys.uw_dec(text)
                noun_ring = ring
                if name.endswith(".feed"):
                    continue
                sgn, cry, _, _ = keys.ring_parts(noun_ring)
                for seed in (sgn, cry):
                    out.update({"%x" % seed, str(seed), keys.hoon_ux(seed)[2:30]})
            except ValueError:
                pass
        return {s for s in out if len(s) > 20}

    def assert_no_secret(self, root=ROOT_A, extra=()):
        d = self.h.id_dir(root)
        hay = "".join(self.h.outputs) + slurp(os.path.join(d, "state.json"))
        for name in ("vere.log", "gateway.log", "fake-argv.json", "post-spawn.txt"):
            if os.path.exists(os.path.join(d, name)):
                hay += slurp(os.path.join(d, name))
        found = self.secrets(root)
        self.assertGreaterEqual(len(found), 5)                 # the ring text and both seeds, several spellings
        for s in set(found) | set(extra):
            self.assertNotIn(s, hay)


class Basics(Case):
    def test_usage_is_exit_2_with_a_result_line(self):
        for argv in ([], ["nope"], ["finalize"], ["begin", "--root-url", "not a url"],
                     ["begin", "--root-url", url("a", 5), "--fief", "203.0.113.7:31337"],
                     ["finalize", "--spawn-url", url("a", 5), "--accept-replies"],
                     ["breach"], ["mock"], ["mock", "rm", "5"], ["setup", "--tag", "x"],
                     ["strict", "on"], ["strict", "off"], ["accept", "~zod"],        # commands that no longer exist
                     ["add-peer", "20", "--accept-replies"],
                     ["status", "--id", "../../etc"]):
            code, res, out = self.h.run(*argv)
            self.assertEqual(code, 2, argv)
            self.assertFalse(res["ok"])
            self.assertTrue(res["error"])
            self.assertEqual(set(res) >= {"ok", "stage", "next_step", "human_action", "error"}, True)

    def test_doctor(self):
        code, res, _ = self.h.run("doctor", "--no-network")
        self.assertEqual((code, res["ok"], res["problems"]), (0, True, []))
        self.assertEqual(res["platform"], paths.platform_tag())
        self.assertEqual(mode(self.h.home), 0o700)

    def test_no_identity(self):
        for argv in (["status"], ["boot"], ["wait"], ["url"], ["peers"], ["stop"], ["revoke"]):
            code, res, _ = self.h.run(*argv)
            self.assertEqual(code, 1, argv)
            self.assertIn("begin", res["next_step"])

    def test_internal_errors_never_print_the_message(self):
        with um.patch.object(cli, "cmd_status", side_effect=RuntimeError("ring 0wSECRETSECRETSECRET")):
            with um.patch.object(cli, "build_parser", cli.build_parser):
                ap = cli.build_parser
            code, res, out = self.h.run("doctor", "--no-network")
        self.assertEqual(code, 0)
        boom = um.Mock(side_effect=ValueError("invalid literal: '0wSECRETSECRETSECRET'"))
        with um.patch.object(release, "install", boom):
            code, res, out = self.h.run("setup")
        self.assertEqual(code, 1)
        self.assertNotIn("SECRET", out)
        self.assertIn("ValueError", res["error"])

    def test_state_refuses_key_material(self):
        idn = state.Identity(77).create()
        idn.s = {"root_id": "77", "stage": "rooted", "nym": keys.uw_enc(1 << 300)}
        with self.assertRaises(RuntimeError):
            idn.save()
        idn.s = {"root_id": "77", "ring": "x"}
        with self.assertRaises(RuntimeError):
            idn.save()
        idn.s = {"root_id": "77", "stage": "rooted", "who": "0x" + "ab" * 80}
        with self.assertRaises(RuntimeError):
            idn.save()
        self.assertFalse(idn.exists())

    def test_lock_is_exclusive(self):
        idn = state.Identity(77).create()
        with idn.lock():
            with self.assertRaises(paths.XgwError) as cm:
                with state.Identity(77).lock():
                    pass
            self.assertEqual(cm.exception.code, 4)


class Setup(Case):
    def tarball(self, members):
        path = os.path.join(self.h.dir, "rel.tar.gz")
        with tarfile.open(path, "w:gz") as tf:
            for name, data in members:
                ti = tarfile.TarInfo(name)
                ti.size = len(data)
                ti.mode = 0o755
                tf.addfile(ti, io.BytesIO(data))
        return path, hashlib.sha256(slurp(path, True)).hexdigest()

    def setUp(self):
        super().setUp()
        shutil.rmtree(os.path.join(self.h.home, "release"))

    def test_pin_table(self):
        self.assertEqual(release.PIN_TAG, "groundwire-alpha-2026.12.1")
        self.assertEqual(release.PINS, {
            "macos-aarch64": "bc34528bc4c5a5d9745d0094cb942c337428745a63741cd5b16ed65fcf748aa1",
            "linux-x86_64": "306210bd13a1c729dc0f5668b40370ed7bb53f344036bcc0ad9b770818d4b275",
            "linux-aarch64": "cf6ab4335bc312b6e8809d74fbde1eccb4ac429814bba1676a57c07828c364ce"})
        self.assertEqual(release.URL % (release.PIN_TAG, "linux-x86_64"),
                         "https://github.com/gwbtc/release/releases/download/groundwire-alpha-2026.12.1/"
                         "groundwire-linux-x86_64.tar.gz")

    def test_install_with_explicit_tag_and_sha(self):
        path, sha = self.tarball([("./gw-vere", b"#!/bin/sh\n"), ("./gw-base.pill", b"pill"),
                                  ("./comet_miner", b"#!/bin/sh\n")])
        os.environ["XGW_RELEASE_URL"] = "file://" + path
        code, res, _ = self.h.run("setup", "--tag", "test-tag", "--sha256", sha)
        self.assertEqual((code, res["ok"], res["release"]["tag"], res["release"]["sha256"]), (0, True, "test-tag", sha))
        d = os.path.join(self.h.home, "release", "test-tag")
        self.assertEqual(sorted(os.listdir(d)), [".sha256", "comet_miner", "gw-base.pill", "gw-vere"])
        self.assertTrue(os.access(os.path.join(d, "gw-vere"), os.X_OK))
        os.environ["XGW_RELEASE_URL"] = "file:///nonexistent"                 # idempotent: no second download
        self.assertEqual(self.h.run("setup", "--tag", "test-tag", "--sha256", sha)[0], 0)

    def test_sha_mismatch_deletes_the_download(self):
        path, sha = self.tarball([("./gw-vere", b"x"), ("./gw-base.pill", b"pill")])
        os.environ["XGW_RELEASE_URL"] = "file://" + path
        code, res, _ = self.h.run("setup", "--tag", "test-tag", "--sha256", "0" * 64)
        self.assertEqual(code, 1)
        self.assertIn("sha256 mismatch", res["error"])
        self.assertEqual(os.listdir(os.path.join(self.h.home, "dl")), [])
        self.assertFalse(os.path.exists(os.path.join(self.h.home, "release", "test-tag")))

    def test_the_pin_is_enforced(self):
        path, sha = self.tarball([("./gw-vere", b"x"), ("./gw-base.pill", b"pill")])
        os.environ["XGW_RELEASE_URL"] = "file://" + path
        code, res, _ = self.h.run("setup")                                    # the pinned tag, another tarball
        self.assertEqual(code, 1)
        self.assertIn("sha256 mismatch", res["error"])
        self.assertFalse(release.installed())
        for argv in (["setup", "--tag", "t"], ["setup", "--sha256", sha], ["setup", "--tag", "t", "--sha256", "zz"],
                     ["setup", "--tag", "../t", "--sha256", sha]):
            self.assertEqual(self.h.run(*argv)[0], 2, argv)

    def test_unsafe_members_are_refused(self):
        for members in ([("../evil", b"x"), ("./gw-vere", b"x"), ("./gw-base.pill", b"p")],
                        [("/tmp/evil", b"x"), ("./gw-vere", b"x"), ("./gw-base.pill", b"p")]):
            path, sha = self.tarball(members)
            os.environ["XGW_RELEASE_URL"] = "file://" + path
            code, res, _ = self.h.run("setup", "--tag", "test-tag", "--sha256", sha)
            self.assertEqual(code, 1, members[0][0])
            self.assertIn("escapes", res["error"])
            self.assertFalse(os.path.exists(os.path.join(self.h.dir, "evil")))
        path, sha = self.tarball([("./gw-vere", b"x")])                       # no pill
        os.environ["XGW_RELEASE_URL"] = "file://" + path
        self.assertEqual(self.h.run("setup", "--tag", "test-tag", "--sha256", sha)[0], 1)

    def test_begin_needs_the_release(self):
        root = mock.post(self.w.x, 42, "alice", "groundwire")
        code, res, _ = self.h.run("begin", "--root-url", url("alice", root), "--mock-x", self.w.x)
        self.assertEqual((code, res["next_step"]), (1, "xgw setup"))


class Begin(Case):
    def test_begin_gives_the_spawn_text(self):
        root, res = self.w.mined()
        ring, who, nym, ugn, cry = test_identity(ROOT_A)
        self.assertEqual(root, ROOT_A)
        self.assertEqual((res["ok"], res["stage"], res["who"], res["nym"]),
                         (True, "mined", obphon.num_to_patp(who), nym))
        self.assertIn("reply to your root post", res["human_action"])
        self.assertIn("finalize", res["next_step"])
        text = res["text"]
        self.assertEqual(text, "%spawn\n\n" + nym + "\n\n" + codec.en_data(ugn, cry))   # one blank line between
        self.assertEqual(text.split("\n"), ["%spawn", "", nym, "", codec.en_data(ugn, cry)])
        self.assertLessEqual(len(text), 280)
        self.assertEqual(codec.parse_event(text), dict(op="spawn", nym=nym, ugn=ugn, cry=cry, fief=None))
        d = self.h.id_dir(root)
        self.assertEqual(slurp(res["text_file"], True), text.encode())        # LF, no trailing newline
        self.assertEqual(res["text_file"], os.path.join(d, "post-spawn.txt"))
        self.assertTrue(res["intent_url"].startswith("https://x.com/intent/post?in_reply_to=%d&text=%%25spawn%%0A%%0A."
                                                    % root))
        st = json.loads(slurp(os.path.join(d, "state.json")))
        self.assertEqual((st["stage"], st["mock"], st["root_id"], st["author_id"], st["screen_name"], st["life"]),
                         ("mined", True, str(root), "42", "alice", 0))
        self.assertEqual(int(st["dat_hex"], 16), codec.make_dat(1, root))
        self.assertEqual(int(st["pass_hex"], 16), keys.ring_to_pass(ring))
        self.assertEqual(os.readlink(os.path.join(self.h.home, "current")), "ids/%d" % root)
        for p, m in ((self.h.home, 0o700), (d, 0o700), (os.path.join(d, "secret"), 0o700),
                     (os.path.join(d, "secret", "ring.uw"), 0o600), (os.path.join(d, "state.json"), 0o600)):
            self.assertEqual(mode(p), m, p)
        self.assertEqual(keys.read_ring(os.path.join(d, "secret", "ring.uw")), ring)
        self.assert_no_secret()

    def test_the_secret_scan_has_teeth(self):
        root, res = self.w.mined()
        ring = keys.read_ring(self.idn().ring)
        for leak in (keys.uw_enc(ring), "seed %x" % keys.ring_parts(ring)[0], str(keys.ring_parts(ring)[1])):
            self.h.outputs.append(leak)
            with self.assertRaises(AssertionError):
                self.assert_no_secret()
            self.h.outputs.pop()
        self.assert_no_secret()

    def test_running_again_prints_the_same_text(self):
        root, res = self.w.mined()
        code, res2, _ = self.h.run("begin")
        self.assertEqual((code, res2["text"], res2["who"]), (3, res["text"], res["who"]))
        code, res3, _ = self.h.run("begin", "--root-url", url("someoneelse", root))
        self.assertEqual((code, res3["text"]), (3, res["text"]))

    def test_remine_archives_the_old_ring(self):
        root, res = self.w.mined()
        code, res2, _ = self.h.run("begin", "--remine")
        self.assertEqual(code, 3)
        names = os.listdir(os.path.join(self.h.id_dir(root), "secret"))
        self.assertEqual(len([n for n in names if n.startswith("ring.remined-")]), 1)
        self.assertIn("ring.uw", names)
        for n in names:
            self.assertEqual(mode(os.path.join(self.h.id_dir(root), "secret", n)), 0o600)

    def test_fief(self):
        root = mock.post(self.w.x, 42, "alice", "groundwire")
        base = ["begin", "--root-url", url("alice", root), "--mock-x", self.w.x]
        self.assertEqual(self.h.run(*base, "--fief", "203.0.113.7:31337")[0], 2)      # no consent
        for bad in ("203.0.113.7", "203.0.113.7:0", "0.1.2.3:5", "224.0.0.1:5", "1.2.3:5", "a.b.c.d:5"):
            self.assertEqual(self.h.run(*base, "--fief", bad, "--publish-ip-ok")[0], 2, bad)
        code, res, _ = self.h.run(*base, "--fief", "203.0.113.7:31337", "--publish-ip-ok")
        self.assertEqual(code, 3)
        ev = codec.parse_event(res["text"])
        self.assertEqual(ev["fief"], (0xcb007107, 31337))
        self.assertEqual(len(res["text"].split("\n\n")[2]), 96)
        self.assertLessEqual(len(res["text"]), 280)
        self.assertEqual(self.idn().get("fief"), {"ip": "203.0.113.7", "port": 31337})

    def test_root_preflight(self):
        reply_to = mock.post(self.w.x, 42, "alice", "groundwire")
        cases = [(mock.post(self.w.x, 42, "alice", "no magic word"), 1, "exactly the word `groundwire`"),
                 (mock.post(self.w.x, 42, "alice", "gm groundwire"), 1, "exactly the word `groundwire`"),
                 (mock.post(self.w.x, 42, "alice", "groundwire!"), 1, "exactly the word `groundwire`"),
                 (mock.post(self.w.x, 42, "alice", "#groundwire"), 1, "exactly the word `groundwire`"),
                 (mock.post(self.w.x, 42, "alice", "groundwired"), 1, "exactly the word `groundwire`"),
                 (mock.post(self.w.x, 42, "alice", "groundwire reply", reply_to=reply_to), 1, "reply")]
        edited = mock.post(self.w.x, 42, "alice", "groundwire")
        mock.edit(self.w.x, edited)
        cases.append((edited, 1, "edited"))
        gone = mock.post(self.w.x, 42, "alice", "groundwire")
        mock.tombstone(self.w.x, gone)
        cases.append((gone, 4, "does not serve"))
        cases.append((gone + 5, 4, "does not serve"))
        for pid, want, word in cases:
            code, res, _ = self.h.run("begin", "--root-url", url("alice", pid), "--mock-x", self.w.x, "--wait", 2)
            self.assertEqual(code, want, word)
            self.assertIn(word, res["error"])
            self.assertFalse(os.path.exists(os.path.join(self.h.id_dir(pid), "secret", "ring.uw")))

    def test_a_capitalised_or_padded_root_is_accepted(self):
        root = mock.post(self.w.x, 42, "alice", " Groundwire\n")              # a phone's auto-capital, a stray newline
        code, res, _ = self.h.run("begin", "--root-url", url("alice", root), "--mock-x", self.w.x)
        self.assertEqual((code, res["stage"]), (3, "mined"), res)

    def test_mining_not_finished_is_exit_4(self):
        root = mock.post(self.w.x, 42, "alice", "groundwire")
        with um.patch.object(miner, "mine_python", lambda *a, **k: None):
            code, res, _ = self.h.run("begin", "--root-url", url("alice", root), "--mock-x", self.w.x)
        self.assertEqual(code, 4)
        self.assertIn("again", res["next_step"])
        self.assertEqual(self.idn().stage, "rooted")

    def test_wrong_name_and_tld_names_are_remined(self):
        root = mock.post(self.w.x, 42, "alice", "groundwire")
        ring, who, _, _, _ = test_identity(ROOT_A)
        other_ring, other_who, _, _, _ = test_identity(ROOT_B)
        calls = []

        def flaky(dat, star, budget, workers=1):
            calls.append(1)
            if len(calls) == 1:
                return (ring, who ^ (1 << 77), 1)            # the miner names a comet its ring does not have
            if len(calls) == 2:
                return (other_ring, other_who, 1)            # a ring mined for another root
            return (ring, who, 1)
        with um.patch.object(miner, "mine_python", flaky):
            with um.patch.object(cli.mnemonym, "has_tld_word", side_effect=[True, False, False]):
                code, res, out = self.h.run("begin", "--root-url", url("alice", root), "--mock-x", self.w.x)
        self.assertEqual(code, 3)
        self.assertEqual(len(calls), 4)                       # wrong name, wrong dat, TLD word, accepted
        self.assertEqual(out.count("re-mining:"), 3)
        self.assertIn("top-level domain", out)
        self.assertEqual(res["who"], obphon.num_to_patp(who))

    def test_kernel_disagreement_stops_everything(self):
        root = mock.post(self.w.x, 42, "alice", "groundwire")
        os.environ["FAKE_KERNEL_LIES"] = "1"
        code, res, _ = self.h.run("begin", "--root-url", url("alice", root), "--mock-x", self.w.x)
        self.assertEqual(code, 1)
        self.assertIn("disagree", res["error"])
        self.assertFalse(os.path.exists(os.path.join(self.h.id_dir(root), "secret", "ring.uw")))
        self.assertFalse(os.path.exists(os.path.join(self.h.id_dir(root), "post-spawn.txt")))

    def test_binary_miner_path(self):
        root = mock.post(self.w.x, 42, "alice", "groundwire")
        ring, who, _, _, _ = test_identity(ROOT_A)
        with um.patch.object(miner, "mine_binary", return_value=(ring, who, 5)) as mb:
            path = os.path.join(self.h.home, "release", release.PIN_TAG, "comet_miner")
            open(path, "w").close()
            code, res, _ = self.h.run("begin", "--root-url", url("alice", root), "--mock-x", self.w.x,
                                      "--miner", "binary")
        self.assertEqual(code, 3)
        self.assertEqual(mb.call_args[0][1:3], (root, miner.STAR))


class Finalize(Case):
    def test_finalize_makes_the_feed(self):
        root, reply = self.w.attested()
        self.assertEqual(reply, SPAWN_A)
        d = self.h.id_dir(root)
        ring0, who, _, _, _ = test_identity(ROOT_A)
        ring = keys.read_ring(os.path.join(d, "secret", "ring.uw"))
        self.assertEqual(ring, keys.ring_with_xtr(ring0, reply))
        feed = slurp(os.path.join(d, "secret", "boot.feed")).strip()
        self.assertEqual(feed, keys.make_feed(who, 0, 1, ring))
        self.assertEqual(mode(os.path.join(d, "secret", "boot.feed")), 0o600)
        st = self.idn()
        self.assertEqual((st.stage, st.get("life"), st.get("rift"), st.get("events")), ("attested", 1, 0, [str(reply)]))
        self.assertEqual(int(st.get("pass_hex"), 16), keys.ring_to_pass(ring))
        code, res, _ = self.h.run("finalize", "--spawn-url", url("alice", reply))       # idempotent
        self.assertEqual((code, res["tip"], res["life"], res["rift"]), (0, str(reply), 1, 0))
        self.assertEqual(self.h.run("finalize", "--spawn-url", url("alice", reply + 5))[0], 1)
        self.assert_no_secret(extra=[feed])

    def test_the_single_newline_layout_still_verifies(self):
        """What tooling wrote before the blank-line layout: the verifier takes both (SPEC 3.3)."""
        root, res = self.w.mined()
        old = res["text"].replace("\n\n", "\n")
        self.assertEqual(old.count("\n"), 2)
        self.assertEqual(codec.parse_event(old), codec.parse_event(res["text"]))
        reply = mock.post(self.w.x, 42, "alice", old, reply_to=root)
        code, res2, _ = self.h.run("finalize", "--spawn-url", url("alice", reply))
        self.assertEqual((code, res2["tip"], res2["life"]), (0, str(reply), 1), res2)

    def test_replies_under_our_own_reply_change_nothing(self):
        """Anyone can reply on X.  A reply under the %spawn post is no reason to refuse it."""
        root, res = self.w.mined()
        reply = mock.post(self.w.x, 42, "alice", res["text"], reply_to=root)
        mock.post(self.w.x, 99, "stranger", "nice ship", reply_to=reply)
        mock.post(self.w.x, 42, "alice", "thanks!", reply_to=reply)            # the owner's own chat reply, too
        self.assertEqual(xapi.fetch(reply, mock_dir=self.w.x)[1]["replies"], 2)
        code, res2, _ = self.h.run("finalize", "--spawn-url", url("alice", reply))
        self.assertEqual((code, res2["stage"], res2["tip"], res2["life"], res2["rift"]),
                         (0, "attested", str(reply), 1, 0), res2)
        self.assertTrue(os.path.exists(os.path.join(self.h.id_dir(root), "secret", "boot.feed")))
        self.assertEqual(keys.ring_parts(keys.read_ring(self.idn().ring))[3], reply)
        for flag in ("--accept-replies", "--accept", "--no-strict", "--strict=off", "--force"):
            self.assertEqual(self.h.run("finalize", "--spawn-url", url("alice", reply), flag)[0], 2, flag)
        opts = {a for p in cli.build_parser()._subparsers._group_actions[0].choices["finalize"]._actions
                for a in p.option_strings}
        self.assertEqual(opts, {"-h", "--help", "--id", "--wait", "--mock-x", "--spawn-url"})
        cmds = set(cli.build_parser()._subparsers._group_actions[0].choices)
        self.assertEqual(cmds & {"strict", "accept"}, set())
        self.assertTrue({"add-peer", "recheck", "forget", "peers"} <= cmds)

    def test_flaws_name_the_recovery(self):
        root, res = self.w.mined()
        text = res["text"]
        cases = [
            (mock.post(self.w.x, 42, "alice", text.replace("\n", " ", 1) + " https://t.co/abc", reply_to=root), "text"),
            (mock.post(self.w.x, 42, "alice", text.replace("%spawn", "%rekey"), reply_to=root), "op"),
            (mock.post(self.w.x, 43, "mallory", text, reply_to=root), "author"),
            (mock.post(self.w.x, 42, "alice", text), "no-event"),
        ]
        ed = mock.post(self.w.x, 42, "alice", text, reply_to=root)
        mock.edit(self.w.x, ed)
        cases.append((ed, "edited"))
        other = mock.post(self.w.x, 42, "alice", "Groundwire")
        cases.append((mock.post(self.w.x, 42, "alice", text, reply_to=other), "root-id"))
        for pid, flaw in cases:
            code, res2, _ = self.h.run("finalize", "--spawn-url", url("alice", pid))
            self.assertEqual((code, res2.get("flaw")), (1, flaw))
            self.assertIn(flaw, res2["error"])
            self.assertIn("delete that reply", res2["next_step"])
            self.assertEqual(self.idn().stage, "mined")
        code, res2, _ = self.h.run("finalize", "--spawn-url", url("alice", root + 99999), "--wait", 2)
        self.assertEqual(code, 4)                                              # not published yet
        code, res2, _ = self.h.run("finalize", "--spawn-url", url("alice", root))
        self.assertEqual((code, res2["flaw"]), (1, "xtr"))

    def test_real_identity_refuses_every_mock_switch(self):
        root, res = self.w.mined()
        idn = self.idn()
        idn.s.update(mock=False, mock_dir=None, x_base=None)
        idn.save()
        reply = mock.post(self.w.x, 42, "alice", res["text"], reply_to=root)
        code, r, _ = self.h.run("finalize", "--spawn-url", url("alice", reply), "--mock-x", self.w.x)
        self.assertEqual(code, 2)
        self.assertIn("REAL identity", r["error"])
        os.environ["XGW_X_BASE"] = "http://127.0.0.1:9"
        self.assertEqual(self.h.run("finalize", "--spawn-url", url("alice", reply))[0], 2)
        self.assertEqual(self.h.run("breach", "begin")[0], 1)                 # (nothing to breach yet)
        os.environ["XGW_X_BASE"] = "https://evil.example"
        self.assertEqual(self.h.run("begin", "--root-url", url("alice", 5))[0], 2)
        del os.environ["XGW_X_BASE"]
        idn.s["stage"] = "up"
        idn.save()
        with um.patch.object(shipmod, "running", lambda i: True):
            code, r, _ = self.h.run("install-desk", "--api-base", "http://127.0.0.1:9")
        self.assertEqual(code, 2)
        self.assertEqual(self.idn().stage, "up")

    @unittest.skipUnless(find_eval(), "no urbit / gw-vere binary found (set XGW_EVAL)")
    def test_hoon_cross_check_runs_when_a_binary_exists(self):
        os.environ["XGW_EVAL"] = find_eval()
        root, res = self.w.mined()
        reply = mock.post(self.w.x, 42, "alice", res["text"], reply_to=root)
        code, r, out = self.h.run("finalize", "--spawn-url", url("alice", reply))
        self.assertEqual((code, r["hoon_check"]), (0, True))
        self.assertNotIn("could not run", out)

    def test_hoon_disagreement_is_fatal(self):
        root, res = self.w.mined()
        reply = mock.post(self.w.x, 42, "alice", res["text"], reply_to=root)
        with um.patch.object(cli, "_hoon_agrees", return_value=False):
            code, r, _ = self.h.run("finalize", "--spawn-url", url("alice", reply))
        self.assertEqual(code, 1)
        self.assertIn("DISAGREES", r["error"])
        self.assertEqual(self.idn().stage, "mined")
        self.assertFalse(self.idn().boot_feed.exists())


class Ship(Case):
    def test_boot_wait_and_the_whole_agent_surface(self):
        root, reply = self.w.attested()
        d = self.h.id_dir(root)
        feed = slurp(os.path.join(d, "secret", "boot.feed")).strip()
        port = free_port()
        # ---- boot
        code, res, _ = self.h.run("boot", "--http-port", port)
        self.assertEqual((code, res["stage"]), (0, "booting"))
        self.assertIn("wait", res["next_step"])
        argv = first_argv(d)
        st = self.idn()
        who = st.get("who")
        rel = os.path.join(self.h.home, "release", release.PIN_TAG)
        self.assertEqual(argv, ["-t", "--loom", "32", "-c", "pier", "-w", who[1:], "-k", "secret/boot.feed",
                                "-B", os.path.join(rel, "gw-base.pill"), "--http-port", str(port),
                                "--http-ip", "127.0.0.1", "-p", str(st.get("ames_port")),
                                "--gateway", "http://127.0.0.1:%d" % st.get("stub")["port"], "-H", "urbit.org"])
        self.assertNotIn("-G", argv)
        self.assertFalse(any("0w" in a for a in argv))                         # the feed is never in argv
        self.assertEqual(self.h.run("boot")[0], 0)                             # already booting: no second ship
        # ---- wait
        code, res, _ = self.h.run("wait", "--wait", 40)
        self.assertEqual((code, res["up"], res["stage"]), (0, True, "up"))
        self.assertFalse(os.path.exists(os.path.join(d, "secret", "boot.feed")))      # single use
        self.assertTrue(os.path.exists(os.path.join(d, "secret", "ring.uw")))
        self.assertIsNone(self.idn().get("stub"))
        self.assertIn("GET /_~_/=lamp=/j", slurp(os.path.join(d, "gateway.log")))
        self.assertEqual(self.h.run("boot")[0], 1)                             # a feed boots a new pier only
        # ---- install-desk: a mock identity needs a mock X server
        self.assertEqual(self.h.run("install-desk")[0], 2)
        self.assertEqual(self.h.run("install-desk", "--api-base", "https://cdn.syndication.twimg.com")[0], 2)
        base = self.w.serve()
        code, res, out = self.h.run("install-desk", "--api-base", base, "--wait", 40)
        self.assertEqual((code, res["stage"], res["registered"]), (0, "installed", True))
        self.assertEqual((res["own"]["state"], res["own"]["life"], res["own"]["rift"], res["own"]["match"]),
                         ("verified", 1, 0, True))
        mount = os.path.join(d, "pier", "x")
        got = sorted(os.path.relpath(os.path.join(a, f), mount) for a, _, fs in os.walk(mount) for f in fs)
        want = sorted(os.path.relpath(os.path.join(a, f), self.w.dist) for a, _, fs in os.walk(self.w.dist) for f in fs)
        self.assertEqual(got, want)                                            # %base's files were cleared
        fake = json.loads(slurp(os.path.join(d, "pier", ".fake.json")))
        self.assertEqual((fake["aeon"]["x"], fake["running"], fake["base"]), (2, True, base))
        code, res, out = self.h.run("install-desk", "--wait", 40)              # again: nothing to do, no commit
        self.assertEqual(code, 0)
        self.assertNotIn("committing", out)
        self.assertEqual(json.loads(slurp(os.path.join(d, "pier", ".fake.json")))["aeon"]["x"], 2)
        # ---- status / url / code
        code, res, _ = self.h.run("status")
        self.assertEqual((code, res["running"], res["stage"], res["who"], res["mock"]), (0, True, "installed", who, True))
        self.assertEqual((res["state"]["registered"], res["state"]["test"], res["state"]["peers"]), (True, True, 0))
        self.assertEqual(set(res["state"]) & {"strict", "loose"}, set())
        own = res["state"]["own"]
        self.assertEqual((own["state"], own["ship"], own["nym"], own["handle"], own["author"], own["root"], own["tip"],
                          own["events"], own["life"], own["rift"], own["match"]),
                         ("verified", who, st.get("nym"), "alice", "42", str(root), str(reply), 1, 1, 0, True))
        code, res, _ = self.h.run("url")
        self.assertEqual((code, res["url"]), (0, "http://localhost:%d/apps/x" % port))
        code, res, out = self.h.run("code")
        self.assertEqual(code, 3)                                              # the HUMAN runs this one
        self.assertIn("yourself", res["human_action"])
        self.assertNotIn("ticlyt", out)
        code, res, out = self.h.run("code", "--show")
        self.assertEqual(code, 0)
        self.assertIn("sampel-ticlyt-migfun-falmel", out)
        self.assertNotIn("ticlyt", out.strip().splitlines()[-1])               # never in the result line
        self.h.outputs.pop()
        # ---- peers
        tip = self.w.peer_thread()
        _, bwho, bnym, _, _ = test_identity(ROOT_B)
        bship = obphon.num_to_patp(bwho)
        self.assertEqual(self.h.run("add-peer", "not-a-url")[0], 2)
        code, res, _ = self.h.run("add-peer", url("bob", ROOT_B))              # the root is not an event post
        self.assertEqual((code, res["why"]), (1, "no-event"))
        code, res, _ = self.h.run("add-peer", url("bob", tip))
        self.assertEqual((code, res["ship"], res["why"], res["tip"], res["rival"], res["replaced"]),
                         (0, bship, None, str(tip), None, False))
        self.assertNotIn("loose", res)
        self.assertIn("hi", res["next_step"])
        code, res, out = self.h.run("peers")
        self.assertEqual((code, len(res["peers"]), res["peers"][0]["ship"], res["peers"][0]["nym"],
                          res["peers"][0]["handle"], res["peers"][0]["status"]), (0, 1, bship, bnym, "bob", "verified"))
        self.assertEqual(set(res["peers"][0]) & {"loose", "accepted"}, set())
        self.assertNotIn("strict", res)
        self.assertEqual(self.h.run("hi", bship)[0], 0)
        # ---- replies decide nothing: strangers replied to B's tip
        mock.set_replies(self.w.x, tip, 2)
        code, res, out = self.h.run("add-peer", str(tip))
        self.assertEqual((code, res["ship"], res["why"], res["rival"]), (0, bship, None, None))
        self.assertIn("hi", res["next_step"])
        self.assertNotIn("replies", out.lower())
        self.assertEqual(self.h.run("peers")[1]["peers"][0]["replies"], 2)     # shown, as information
        self.assertNotIn("loose", self.h.run("status")[1]["state"])
        # ---- the fork rule (SPEC 7.1).  B's account posts a SECOND %spawn reply to its root: a later branch
        _, _, _, bugn, _ = test_identity(ROOT_B)
        cry2 = keys.seed_pub(keys.new_seed())
        late = mock.post(self.w.x, 43, "bob", codec.event_text("spawn", bnym, codec.en_data(bugn, cry2)), reply_to=ROOT_B)
        self.assertGreater(late, tip)
        code, res, _ = self.h.run("add-peer", url("bob", late))                # the later reply loses
        self.assertEqual((code, res["why"], res["ship"]), (1, "conflict", None))
        self.assertIn("LATER branch", res["error"])
        self.assertIn("peers", res["next_step"])
        peer = self.h.run("peers")[1]["peers"][0]
        self.assertEqual((peer["tip"], peer["rival"]), (str(tip), str(late)))  # the pin stays; the loser is noted
        self.assertIn("fork", self.h.outputs[-1])
        # a newer event on the pinned chain is a normal update; its own first event is then a stale claim
        rekey = mock.post(self.w.x, 43, "bob", codec.event_text("rekey", bnym, codec.en_data(bugn, cry2)), reply_to=tip)
        code, res, _ = self.h.run("add-peer", url("bob", rekey))
        self.assertEqual((code, res["ship"], res["tip"], res["rival"], res["replaced"]),
                         (0, bship, str(rekey), str(late), False))
        code, res, _ = self.h.run("add-peer", url("bob", tip))
        self.assertEqual((code, res["why"]), (1, "regress"))
        self.assertIn("NEWEST", res["next_step"])
        self.assertEqual(self.h.run("peers")[1]["peers"][0]["life"], 2)
        # our own thread is not a peer
        code, res, _ = self.h.run("add-peer", url("alice", reply))
        self.assertEqual((code, res["why"]), (1, "ours"))
        self.assertEqual(len(self.h.run("peers")[1]["peers"]), 1)
        self.assertEqual(self.h.run("accept", bship)[0], 2)                    # no such commands any more
        self.assertEqual(self.h.run("strict", "on")[0], 2)
        code, res, _ = self.h.run("recheck", bship)
        self.assertEqual((code, res["peer"]["ship"]), (0, bship))
        self.assertEqual(self.h.run("recheck", "~zod")[0], 1)                  # not a peer
        for bad in ("~nope", "zod; rm", "~zod]", "~sampel-palnet-"):
            self.assertEqual(self.h.run("recheck", bad)[0], 2, bad)
        code, res, _ = self.h.run("forget", bship)
        self.assertEqual((code, res["peer"]["status"]), (0, "forgot"))
        code, res, _ = self.h.run("hi", bship)
        self.assertEqual(code, 1)
        self.assertIn("60 s", res["error"])
        # ---- stop / start / restart
        pid = shipmod.read_pid(self.idn())
        code, res, _ = self.h.run("stop")
        self.assertEqual((code, res["running"]), (0, False))
        self.assertFalse(shipmod._alive(pid))
        self.assertEqual(self.h.run("status")[1]["running"], False)
        self.assertEqual(self.h.run("peers")[0], 1)
        self.assertIn("start", self.h.run("peers")[1]["next_step"])
        code, res, _ = self.h.run("start")
        self.assertEqual(code, 0)
        self.assertEqual(self.h.run("wait", "--wait", 40)[0], 0)
        argv2 = json.loads(slurp(os.path.join(d, "fake-argv.json")).splitlines()[-1])
        self.assertEqual(argv2, ["-t", "--loom", "32", "-p", str(st.get("ames_port")), "--http-port", str(port),
                                 "--http-ip", "127.0.0.1", "pier"])
        self.assertEqual(self.h.run("wait", "--wait", 40)[0], 0)
        self.assertEqual(len(self.h.run("peers")[1]["peers"]), 1)              # the ship kept its state
        code, res, _ = self.h.run("restart")
        self.assertEqual(code, 0)
        self.assertNotEqual(res["pid"], pid)
        self.assertEqual(self.h.run("wait", "--wait", 40)[0], 0)
        # ---- breach
        code, res, _ = self.h.run("breach", "begin")
        self.assertEqual((code, res["stage"]), (3, "installed"))
        btext = res["text"]
        ring = keys.read_ring(os.path.join(d, "secret", "ring.uw"))
        nxt = keys.read_ring(os.path.join(d, "secret", "ring.next.uw"))
        self.assertEqual(mode(os.path.join(d, "secret", "ring.next.uw")), 0o600)
        self.assertEqual(keys.ring_parts(nxt)[0], keys.ring_parts(ring)[0])    # same signing seed
        self.assertNotEqual(keys.ring_parts(nxt)[1], keys.ring_parts(ring)[1])  # new messaging seed
        ev = codec.parse_event(btext)
        self.assertEqual((ev["op"], ev["nym"], ev["ugn"]), ("breach", st.get("nym"), codec.split_pass(keys.ring_to_pass(ring))[0]))
        self.assertEqual(slurp(os.path.join(d, "post-breach-2.txt")), btext)
        self.assertIn("in_reply_to=%d&" % reply, res["intent_url"])            # under the LAST event
        self.assertIn("LAST post", res["human_action"])
        self.assertEqual(self.h.run("breach", "begin")[1]["text"], btext)      # again: the same text
        self.assertTrue(self.h.run("status")[1]["breach_pending"])
        breach = mock.post(self.w.x, 42, "alice", btext, reply_to=reply)
        mock.set_replies(self.w.x, breach, 3)                                  # replies under it change nothing
        self.assertEqual(self.h.run("breach", "finalize", "--url", url("alice", breach), "--accept-replies")[0], 2)
        self.assertTrue(shipmod.running(self.idn()))                           # a usage error touched nothing
        self.assertTrue(os.path.isdir(os.path.join(d, "pier", ".urb")))
        code, res, _ = self.h.run("breach", "finalize", "--url", url("alice", breach))
        self.assertEqual((code, res["stage"], res["life"], res["rift"], res["tip"]), (0, "attested", 2, 1, str(breach)))
        self.assertFalse(shipmod.running(self.idn()))
        self.assertFalse(os.path.exists(os.path.join(d, "pier")))
        self.assertTrue(os.path.isdir(os.path.join(d, "archive", "pier.life1", ".urb")))
        self.assertTrue(os.path.exists(os.path.join(d, "archive", "pier.life1", "DO-NOT-BOOT")))
        self.assertEqual(keys.read_ring(os.path.join(d, "secret", "ring.life1.uw")), ring)   # never deleted
        self.assertFalse(os.path.exists(os.path.join(d, "secret", "ring.next.uw")))
        ring2 = keys.read_ring(os.path.join(d, "secret", "ring.uw"))
        self.assertEqual(ring2, keys.ring_with_xtr(nxt, breach))
        feed2 = slurp(os.path.join(d, "secret", "boot.feed")).strip()
        self.assertEqual(feed2, keys.make_feed(obphon.patp_to_num(who), 1, 2, ring2))
        st2 = self.idn()
        self.assertEqual((st2.get("life"), st2.get("rift"), st2.get("events"), st2.get("breach")),
                         (2, 1, [str(reply), str(breach)], None))
        self.assertEqual(self.h.run("breach", "finalize", "--url", url("alice", breach))[0], 1)   # nothing pending
        # ---- the new pier
        self.assertEqual(self.h.run("boot", "--http-port", port)[0], 0)
        self.assertEqual(self.h.run("wait", "--wait", 40)[0], 0)
        code, res, _ = self.h.run("install-desk", "--api-base", base, "--wait", 40)
        self.assertEqual((code, res["own"]["life"], res["own"]["rift"], res["own"]["match"]), (0, 2, 1, True))
        # ---- revoke
        code, res, out = self.h.run("revoke")
        self.assertEqual((code, res["stage"]), (3, "revoked"))
        self.assertIn("ROOT post", res["human_action"])
        self.assertIn(str(root), res["root_url"])
        self.assertEqual(self.idn().stage, "revoked")
        self.assertEqual(self.h.run("begin")[0], 1)
        self.assertEqual(self.h.run("stop")[0], 0)
        # ---- nothing secret anywhere outside secret/
        self.assert_no_secret(extra=[feed, feed2, feed[2:40], feed2[2:40]])
        for name in os.listdir(os.path.join(d, "secret")):
            self.assertEqual(mode(os.path.join(d, "secret", name)), 0o600, name)
        self.assertEqual(mode(os.path.join(d, "vere.log")), 0o600)

    def test_a_fork_switch_is_reported(self):
        """SPEC 7.1, loser first then winner: the later branch is added first, then the earlier one replaces it."""
        self.w.installed()
        tip = self.w.peer_thread()                                             # B's first %spawn reply: the EARLIER one
        _, bwho, bnym, bugn, _ = test_identity(ROOT_B)
        bship = obphon.num_to_patp(bwho)
        cry2 = keys.seed_pub(keys.new_seed())
        late = mock.post(self.w.x, 43, "bob", codec.event_text("spawn", bnym, codec.en_data(bugn, cry2)), reply_to=ROOT_B)
        mock.post(self.w.x, 99, "stranger", codec.event_text("spawn", bnym, codec.en_data(bugn, cry2)), reply_to=ROOT_B)
        code, res, _ = self.h.run("add-peer", url("bob", late))                # this verifier has only seen the later one
        self.assertEqual((code, res["ship"], res["tip"], res["rival"], res["replaced"]),
                         (0, bship, str(late), None, False))
        code, res, out = self.h.run("add-peer", url("bob", tip))               # shown the earlier one: it converges
        self.assertEqual((code, res["ship"], res["tip"], res["rival"], res["replaced"]),
                         (0, bship, str(tip), str(late), True))
        self.assertIn("REPLACED", out)
        peer = self.h.run("peers")[1]["peers"][0]
        self.assertEqual((peer["tip"], peer["rival"], peer["life"]), (str(tip), str(late), 1))
        code, res, _ = self.h.run("add-peer", url("bob", late))                # and it does not go back
        self.assertEqual((code, res["why"]), (1, "conflict"))
        code, res, _ = self.h.run("add-peer", url("bob", tip))                 # the winner again: nothing new
        self.assertEqual((code, res["replaced"], res["tip"]), (0, False, str(tip)))
        self.assertEqual(len(self.h.run("peers")[1]["peers"]), 1)
        # an agent that ignores the poke (an older desk, whose %add had another shape) is said so, not waited for
        with um.patch.object(shipmod.Ship, "poke_x", lambda self, noun: None):
            code, res, _ = self.h.run("add-peer", "20")
        self.assertEqual(code, 1)
        self.assertIn("install-desk", res["next_step"])

    def test_public_http_and_fief_port(self):
        root = mock.post(self.w.x, 42, "alice", "groundwire")
        code, res, _ = self.h.run("begin", "--root-url", url("alice", root), "--mock-x", self.w.x,
                                  "--fief", "127.0.0.1:%d" % 31337, "--publish-ip-ok")     # loopback: mock only
        self.assertEqual(code, 3)
        reply = mock.post(self.w.x, 42, "alice", res["text"], reply_to=root)
        self.assertEqual(self.h.run("finalize", "--spawn-url", url("alice", reply))[0], 0)
        self.assertEqual(self.h.run("boot", "--ames-port", 5)[0], 2)           # must be the published port
        self.assertEqual(self.h.run("boot", "--public-http", "--http-port", free_port())[0], 0)
        argv = first_argv(self.h.id_dir(root))
        self.assertNotIn("--http-ip", argv)
        self.assertEqual(argv[argv.index("-p") + 1], "31337")

    def test_wait_reports_a_dead_boot(self):
        root, reply = self.w.attested()
        code, res, _ = self.h.run("boot", "--gateway", "http://127.0.0.1:1", "--http-port", free_port())
        self.assertEqual(code, 0)
        time.sleep(1.5)
        code, res, _ = self.h.run("wait", "--wait", 20)
        self.assertEqual(code, 1)
        self.assertIn("gateway", res["error"])
        self.assertTrue(self.idn().boot_feed.exists())                         # kept: the boot did not happen
        self.assertEqual(self.h.run("boot", "--http-port", free_port())[0], 0)  # and it can be tried again
        self.assertEqual(self.h.run("wait", "--wait", 40)[0], 0)

    def test_wait_refuses_a_ship_with_another_name(self):
        os.environ["FAKE_OUR"] = "~zod"
        root, reply = self.w.attested()
        self.assertEqual(self.h.run("boot", "--http-port", free_port())[0], 0)
        code, res, _ = self.h.run("wait", "--wait", 40)
        self.assertEqual(code, 1)
        self.assertIn("NOT THE ONE MINED", res["error"])
        self.assertTrue(self.idn().boot_feed.exists())
        self.assertEqual(self.idn().stage, "booting")

    def test_wait_exits_4_while_the_ship_is_silent(self):
        root, reply = self.w.attested()
        idn = self.idn()
        idn.s["stage"] = "booting"
        idn.save()
        with um.patch.object(shipmod, "running", lambda i: True):
            code, res, _ = self.h.run("wait", "--wait", 3)
        self.assertEqual((code, res["up"]), (4, False))


class InstallDesk(Case):
    def up(self, **env):
        os.environ.update(env)
        return self.w.up()

    def test_wrong_kernel(self):
        self.up(FAKE_ZUSE="409")
        code, res, _ = self.h.run("install-desk", "--api-base", self.w.serve(), "--wait", 30)
        self.assertEqual(code, 1)
        self.assertIn("408", res["error"])

    def test_jael_refusal_is_reported(self):
        self.up(FAKE_JAEL_REFUSES="1")
        with um.patch.object(desk, "REGISTER_LIMIT", 1):
            code, res, _ = self.h.run("install-desk", "--api-base", self.w.serve(), "--wait", 30)
        self.assertEqual(code, 1)
        self.assertIn("Jael's watch was refused", res["error"])
        self.assertEqual(self.idn().stage, "up")

    def test_a_dropped_commit_is_not_taken_for_success(self):
        self.up(FAKE_NO_COMMIT="1")
        code, res, _ = self.h.run("install-desk", "--api-base", self.w.serve(), "--wait", 6)
        self.assertEqual((code, res["step"]), (4, "commit"))                   # the ack came; the aeon did not move
        self.assertEqual(self.idn().stage, "up")
        with um.patch.object(desk, "COMMIT_LIMIT", 0):
            code, res, _ = self.h.run("install-desk", "--api-base", self.w.serve(), "--wait", 6)
        self.assertEqual(code, 1)
        self.assertIn("Clay took no commit", res["error"])

    def test_markless_file_is_caught_before_the_commit(self):
        self.up()
        with open(os.path.join(self.w.dist, "README.md"), "w") as fh:
            fh.write("x")
        code, res, _ = self.h.run("install-desk", "--api-base", self.w.serve(), "--wait", 30)
        self.assertEqual(code, 1)
        self.assertIn("README.md", res["error"])
        self.assertNotIn("x", json.loads(slurp(os.path.join(self.h.id_dir(ROOT_A), "pier", ".fake.json")))["aeon"])

    def test_own_chain_failure_is_exit_1(self):
        root, reply = self.up()
        mock.edit(self.w.x, reply)                                             # our own reply was edited
        code, res, _ = self.h.run("install-desk", "--api-base", self.w.serve(), "--wait", 30)
        self.assertEqual(code, 1)
        self.assertIn("edited", res["error"])

    def test_check_marks(self):
        self.assertEqual(desk.check_marks(self.w.dist), [])
        for rel, word in (("noext", "no extension"), ("a.json", "mar/json.hoon"), (".hidden", "hidden"),
                          ("desk.ship", "must not")):
            p = os.path.join(self.w.dist, rel)
            open(p, "w").close()
            self.assertTrue(any(word in b for b in desk.check_marks(self.w.dist)), rel)
            os.unlink(p)
        m1 = desk.manifest(self.w.dist)
        with open(os.path.join(self.w.dist, "app", "x.hoon"), "a") as fh:
            fh.write("::\n")
        self.assertNotEqual(desk.manifest(self.w.dist), m1)
        os.unlink(os.path.join(self.w.dist, "app", "x.hoon"))
        self.assertIn("app/x.hoon is missing", desk.check_marks(self.w.dist))

    def test_not_running(self):
        self.w.attested()
        code, res, _ = self.h.run("install-desk")
        self.assertEqual(code, 1)
        self.assertIn("boot", res["next_step"])


class MockCommands(Case):
    def test_mock_commands(self):
        d = self.w.x
        code, res, out = self.h.run("mock", "post", "--dir", d, "--author-id", 42, "--handle", "alice",
                                    "--text", "groundwire")
        self.assertEqual((code, res["id"], res["url"]), (0, str(ROOT_A), url("alice", ROOT_A)))
        tf = os.path.join(self.h.dir, "t.txt")
        with open(tf, "w") as fh:
            fh.write("%spawn\n.a.b\nxyz")
        code, res, _ = self.h.run("mock", "post", "--dir", d, "--author-id", 42, "--handle", "alice",
                                  "--reply-to", url("alice", ROOT_A), "--text-file", tf)
        self.assertEqual((code, res["id"]), (0, str(SPAWN_A)))
        fetch = lambda pid: __import__("xgw.xapi").xapi.fetch(pid, mock_dir=d)
        self.assertEqual(fetch(SPAWN_A)[1]["text"], "%spawn\n.a.b\nxyz")
        self.assertEqual(fetch(ROOT_A)[1]["replies"], 1)
        os.environ["XGW_MOCK_DIR"] = d
        self.assertEqual(self.h.run("mock", "set-replies", ROOT_A, 7)[0], 0)
        self.assertEqual(fetch(ROOT_A)[1]["replies"], 7)
        self.assertEqual(self.h.run("mock", "edit", SPAWN_A)[0], 0)
        self.assertTrue(fetch(SPAWN_A)[1]["edited"])
        self.assertEqual(self.h.run("mock", "tombstone", SPAWN_A)[0], 0)
        self.assertEqual(fetch(SPAWN_A), ("gone", "tombstone"))
        self.assertEqual(self.h.run("mock", "rm", SPAWN_A)[0], 0)
        self.assertEqual(fetch(SPAWN_A), ("gone", "not-found"))
        self.assertEqual(self.h.run("mock", "rm", SPAWN_A)[0], 1)
        self.assertEqual(self.h.run("mock", "edit", 5)[0], 1)
        self.assertEqual(self.h.run("mock", "post", "--author-id", 1, "--handle", "a")[0], 2)
        self.assertEqual(self.h.run("mock", "post", "--author-id", 1, "--handle", "a", "--text", "x",
                                    "--text-file", tf)[0], 2)


class Pieces(unittest.TestCase):
    def test_lamp_stub(self):
        import urllib.error
        import urllib.request
        srv = gateway.serve_lamp_stub(0)
        t = threading.Thread(target=srv.serve_forever, daemon=True)
        t.start()
        try:
            base = "http://127.0.0.1:%d" % srv.server_address[1]
            with um.patch("sys.stderr", io.StringIO()):
                with urllib.request.urlopen(base + "/_~_/=lamp=/j", timeout=10) as r:
                    self.assertEqual((r.status, r.read()), (200, b"\x02"))
                with self.assertRaises(urllib.error.HTTPError) as cm:
                    urllib.request.urlopen(base + "/_~_/=turf=/j", timeout=10)
                self.assertEqual(cm.exception.code, 404)
                cm.exception.close()
        finally:
            srv.shutdown()
            srv.server_close()

    def test_http_ports_file(self):
        class I:
            pier = None
        d = tempfile.mkdtemp(prefix="xgw-test-")
        try:
            from pathlib import Path
            I.pier = Path(d)
            self.assertIsNone(shipmod.http_port(I))
            (I.pier / ".http.ports").write_text("12321 insecure loopback\n8443 secure public\n8081 insecure public\n")
            self.assertEqual(shipmod.http_port(I), 8081)
            (I.pier / ".http.ports").write_text("12321 insecure loopback\n")
            self.assertEqual(shipmod.http_port(I), 12321)
        finally:
            shutil.rmtree(d)

    def test_connsock_without_a_ship(self):
        d = tempfile.mkdtemp(prefix="xgw-test-")
        try:
            c = ConnSock(d, timeout=2)
            self.assertFalse(c.alive())
            with self.assertRaises(ConnError):
                c.khan_eval("(pure:m !>('ok'))")
            os.makedirs(os.path.join(d, ".urb"))
            with self.assertRaises(ConnError):
                c.khan_eval("(pure:m !>('ok'))")
        finally:
            shutil.rmtree(d)

    def test_goof_text(self):
        from xgw import noun as N
        g = GoofError((N.tas("timeout"), N.nlist([(N.tas("leaf"), N.nlist(b"too slow"))])))
        self.assertEqual((g.mote, g.lines), ("timeout", ["too slow"]))
        self.assertIsInstance(g, ConnError)

    def test_selftest_and_evalcheck_exist(self):
        self.assertTrue(os.path.exists(os.path.join(str(paths.REPO), "tools", "evalcheck.py")))
        self.assertTrue(os.access(os.path.join(str(paths.REPO), "xgw"), os.X_OK))


if __name__ == "__main__":
    unittest.main()
