"""The xgw command line (CONTRACT 5.2).

Every command: no prompt, no stdin, done within --wait seconds, and the LAST stdout line is
`XGW-RESULT {"ok":..,"stage":..,"next_step":..,"human_action":..,"error":.., ...}`.
Exit codes: 0 done, 1 failure, 2 usage, 3 a human must act, 4 not finished (run the same command again).
Rings and feeds are read from and written to 0600 files only; nothing here prints them, and an unexpected
exception is reported by class and location, never by message (a message can quote a value).
"""
import argparse
import json
import os
import shutil
import socket
import sys
import time
import traceback

from . import codec, desk, gateway, keys, miner, mnemonym, mock, obphon, paths, release, state, verify, xapi
from . import ship as shipmod
from .connsock import ConnError, GoofError
from .paths import XgwError

LOOPBACK = ("http://127.0.0.1:", "http://localhost:")
RECOVERY = "delete that reply on X, run `xgw begin --remine`, post the new text, then finalize again"
FLAWS = {
    "author": "the reply was posted from a different account than the root post",
    "edited": "a post of the thread was edited; an edited post never verifies",
    "link": "the post is not a direct reply to the previous post of the thread",
    "no-event": "that URL is the root post itself, not the reply",
    "root-text": "the root post's text must be exactly the word `groundwire`",
    "root-id": "the reply is not under the root post this identity was mined for",
    "text": "the reply's text is not exactly the text xgw gave (X changed it, or it was retyped)",
    "nym": "the name line of the reply is not this identity's",
    "ugn": "the key data of the reply is not this identity's signing key",
    "cry": "the key data of the reply is not this identity's messaging key",
    "fief": "the published address is not usable (port 0, or a reserved address)",
    "order": "the reply's id is not newer than its parent's",
    "op": "the thread's events are out of order (%spawn must be first, and only first)",
    "event-id": "X served a different post than the one asked for",
    "xtr": "the reply's id is not newer than the root post's",
    "count": "the thread is longer than 32 events",
    "name": "the keys do not give this identity's name",
    "pass": "internal: the pass does not parse", "dat": "internal: the dat does not parse",
    "kelvin": "internal: wrong kelvin",
}


# why the agent ignored a thread that is valid by itself (SPEC 6.3, 7.1), and what to do about it
POLICY = {
    "conflict": ("that post is on the LATER branch of a fork: the thread's author also posted an EARLIER reply to the "
                 "same post, and the earlier reply is the one every verifier follows",
                 "xgw peers shows the chain this ship follows; ask the peer for the URL of its newest event on it"),
    "regress": ("that post is an older event of the chain this ship already holds for that peer",
                "give the URL of the peer's NEWEST event post"),
    "ours": ("that thread is this ship's own identity", "xgw status shows it"),
}


class _Parser(argparse.ArgumentParser):
    def error(self, message):
        raise XgwError("usage: %s" % message, 2, next_step="xgw --help")


def say(*lines):
    for line in lines:
        sys.stdout.write(str(line) + "\n")


def _emit(ok, stage, next_step="", human_action=None, error=None, **extra):
    d = {"ok": bool(ok), "stage": stage or "", "next_step": next_step or "", "human_action": human_action,
         "error": error}
    for k, v in extra.items():
        if k not in d:
            d[k] = v
    sys.stdout.write("XGW-RESULT " + json.dumps(d, sort_keys=False) + "\n")
    sys.stdout.flush()


def done(stage, next_step="", **extra):
    return (0, dict(ok=True, stage=stage, next_step=next_step, **extra))


def human(stage, action, next_step="", **extra):
    return (3, dict(ok=True, stage=stage, next_step=next_step, human_action=action, **extra))


# ----------------------------------------------------------------------------------------- helpers
def _deadline(args):
    return time.time() + max(1.0, float(args.wait))


def _x_source(args, idn=None):
    """(mock_dir, base) for fetches.  A real identity refuses every mock switch."""
    env_base = os.environ.get("XGW_X_BASE") or None
    mock_dir = getattr(args, "mock_x", None)
    if env_base is not None and not env_base.startswith(LOOPBACK):
        raise XgwError("XGW_X_BASE must be http://127.0.0.1:<port> or http://localhost:<port> (a mock server)", 2)
    if idn is not None:
        if not idn.get("mock"):
            if mock_dir or env_base:
                raise XgwError("this is a REAL identity: it refuses --mock-x and XGW_X_BASE", 2,
                               next_step="unset XGW_X_BASE and drop --mock-x")
            return None, None
        return (mock_dir or idn.get("mock_dir")), (env_base or idn.get("x_base"))
    return mock_dir, env_base


def _fetcher(mock_dir, base):
    return lambda pid: xapi.fetch(pid, base=base, mock_dir=mock_dir)


def _fetch_wait(fetch, pid, until):
    """Fetch, repeating while X says `gone` or `retry`, until `until`."""
    while True:
        kind, val = fetch(pid)
        if kind in ("post", "junk") or time.time() + 2 >= until:
            return kind, val
        time.sleep(2)


def _parse_fief(text, test):
    try:
        ip_s, port_s = text.rsplit(":", 1)
        parts = [int(x) for x in ip_s.split(".")]
        port = int(port_s)
        if len(parts) != 4 or any(not (0 <= x <= 255) for x in parts):
            raise ValueError
    except ValueError:
        raise XgwError("--fief takes IPv4:PORT, for example 203.0.113.7:31337", 2) from None
    ip = (parts[0] << 24) | (parts[1] << 16) | (parts[2] << 8) | parts[3]
    if not codec.fief_ok(ip, port, test):
        raise XgwError("--fief %s is not a publishable address (port 1..65535; not 0.x, 127.x or 224+)" % text, 2)
    return {"ip": ip_s, "port": port}


def _fief_tuple(f):
    if not f:
        return None
    a, b, c, d = (int(x) for x in f["ip"].split("."))
    return ((a << 24) | (b << 16) | (c << 8) | d, int(f["port"]))


def _fief_dict(t):
    if t is None:
        return None
    return {"ip": "%d.%d.%d.%d" % (t[0] >> 24, (t[0] >> 16) & 255, (t[0] >> 8) & 255, t[0] & 255), "port": t[1]}


def _who(idn):
    return obphon.patp_to_num(idn.get("who"))


def _ship_arg(text):
    """A @p from the command line -> its canonical text (it is put into a Hoon expression)."""
    try:
        n = obphon.patp_to_num(text if text.startswith("~") else "~" + text)
        canon = obphon.num_to_patp(n)
    except (ValueError, KeyError, IndexError):
        raise XgwError("%r is not a ship name" % text[:80], 2) from None
    if canon != (text if text.startswith("~") else "~" + text):
        raise XgwError("%r is not a canonical ship name" % text[:80], 2)
    return canon


def _peer_path(who):
    return "peer/(scot %%p %s)" % who


def _need_running(idn):
    if not idn.at_least("up") or idn.stage == "revoked" and not idn.pier.exists():
        raise XgwError("this identity has no running ship yet (stage %s)" % idn.stage, 1, next_step=_next(idn))
    if not shipmod.running(idn):
        raise XgwError("the ship is not running", 1, next_step="xgw start, then xgw wait")
    return shipmod.Ship(idn)


def _next(idn):
    return {"rooted": "xgw begin (run it again)", "mined": "xgw finalize --spawn-url <URL of your reply>",
            "attested": "xgw boot", "booting": "xgw wait", "up": "xgw install-desk", "installed": "xgw status",
            "revoked": "nothing: this identity is revoked"}.get(idn.stage, "xgw status")


def _conn(fn):
    """Run a ship call; a conn failure becomes exit 4 (not answered) or 1 (the ship refused)."""
    try:
        return fn()
    except GoofError as e:
        raise XgwError("the ship refused: %s" % e, 1, next_step="xgw status") from None
    except ConnError as e:
        raise XgwError("the ship did not answer (%s)" % e, 4, next_step="run the same command again") from None


# ----------------------------------------------------------------------------------------- doctor / setup
def cmd_doctor(args):
    problems = []
    plat = paths.platform_tag()
    if plat is None:
        problems.append("no Groundwire release build for this OS / CPU (macOS arm64, Linux x86_64 / arm64 only)")
    if sys.version_info < (3, 9):
        problems.append("Python 3.9 or newer is needed")
    try:
        home = paths.ensure_home()
        probe = home / ".doctor"
        paths.write_private(probe, "ok")
        os.unlink(probe)
        free = shutil.disk_usage(str(home)).free
        if free < 3 << 30:
            problems.append("less than 3 GB free under %s" % home)
        elif free < 10 << 30:
            say("warning: less than 10 GB free under %s (a pier grows)" % home)
    except XgwError:
        raise
    except OSError as e:
        problems.append("cannot write under XGW_HOME (%s)" % e.__class__.__name__)
    if not hasattr(socket, "AF_UNIX"):
        problems.append("no AF_UNIX sockets (the ship's control socket needs them)")
    if not args.no_network:
        for host in ("github.com", "cdn.syndication.twimg.com"):
            try:
                socket.create_connection((host, 443), timeout=10).close()
            except OSError:
                problems.append("cannot reach %s:443 (a sandbox must allow this host)" % host)
    for p in problems:
        say("problem: " + p)
    if problems:
        return (1, dict(ok=False, stage="doctor", next_step="fix the problems, then xgw doctor",
                        error="; ".join(problems), platform=plat, problems=problems))
    return done("doctor", "xgw setup", platform=plat, problems=[])


def cmd_setup(args):
    info = release.install(args.tag, args.sha256)
    say("release %s (%s) is installed and its sha256 matches" % (info["tag"], info["platform"]))
    return done("setup", "ask the human for their root post URL, then xgw begin --root-url <URL>", release=info)


# ----------------------------------------------------------------------------------------- begin
class _Remine(Exception):
    pass


def _check_mined(ring, claimed, dat, vere):
    """Every post-check on a freshly mined ring.  -> (who, nym, pass, ugn, cry).  _Remine = try another."""
    sgn, _, rdat, xtr = keys.ring_parts(ring)
    if rdat != dat or xtr != 0:
        raise _Remine("the miner used a different dat")
    pas = keys.ring_to_pass(ring)
    sp = codec.split_pass(pas)
    if sp is None:
        raise _Remine("the mined pass does not parse")
    ugn, cry = sp[0], sp[1]
    if not codec.on_curve(ugn):
        raise _Remine("the signing key is not a usable curve point")
    who = codec.fig(ugn, dat)
    if who != claimed:
        raise _Remine("the miner printed a name its ring does not have")       # the miner wrong-name guard
    if not codec.star_ok(who) or (who & 0xffff) != miner.STAR:
        raise _Remine("the name is not under the star")
    nym = mnemonym.nym_of(who)
    if nym is None or mnemonym.has_tld_word(nym):
        raise _Remine("the name's words include a top-level domain")           # the TLD-hazard re-mine
    if miner.kernel_name(vere, pas) != who:
        raise XgwError("this tool and the kernel disagree about the name of the mined key. Nothing was written",
                       1, next_step="stop and report this; do not post anything")
    return who, nym, pas, ugn, cry


def _spawn_text(op, nym, ugn, cry, fief):
    data = codec.en_data(ugn, cry, fief)
    text = codec.event_text(op, nym, data)
    back = codec.parse_event(text)
    if len(text) > 280 or back != dict(op=op, nym=nym, ugn=ugn, cry=cry, fief=fief) or \
            codec.tokens(text) != ["%" + op, nym, data]:
        raise XgwError("internal: the post text does not parse back to itself", 1)
    return text


def _show_post(idn, text, path, reply_to, what):
    url = xapi.intent_url(text, reply_to)
    say("", "ship:  %s" % idn.get("who"), "nym:   %s" % idn.get("nym"), "",
        "Post exactly this text as a reply to %s (from the same account; do not edit it afterwards):" % what,
        "", "```", text, "```", "", "the same text is in: %s" % path, "prefilled composer:  %s" % url, "")
    return url


def cmd_begin(args):
    until = _deadline(args)
    if args.fief and not args.publish_ip_ok:
        raise XgwError("--fief publishes this machine's IP address next to the X handle, permanently; "
                       "add --publish-ip-ok only if the human said yes", 2)
    if args.root_url:
        try:
            root = xapi.url_to_id(args.root_url)
        except ValueError:
            raise XgwError("--root-url is not a post URL (https://x.com/<handle>/status/<digits>)", 2) from None
        idn = state.Identity(root)
        fresh = not idn.exists()
        if not fresh:
            idn.load()
    else:
        idn = state.resolve(args.id)
        fresh = False
    mock_dir, base = _x_source(args, None if fresh else idn)
    is_mock = bool(mock_dir or base) if fresh else bool(idn.get("mock"))
    with idn.create().lock():
        if fresh:
            idn.s = {"root_id": str(idn.root_id), "stage": "rooted", "mock": is_mock, "life": 0, "rift": 0,
                     "events": [], "fief": None, "breach": None, "release_tag": release.PIN_TAG,
                     "mock_dir": os.path.abspath(mock_dir) if mock_dir else None, "x_base": base}
        if idn.stage == "revoked":
            raise XgwError("this identity is revoked", 1)
        if idn.at_least("attested"):
            say("this identity is already finalized as %s" % idn.get("who"))
            return done(idn.stage, _next(idn), who=idn.get("who"), nym=idn.get("nym"))
        fief = _parse_fief(args.fief, is_mock) if args.fief else None
        if idn.stage == "mined" and not args.remine:
            if args.fief and fief != idn.get("fief"):
                raise XgwError("a text was already made for this identity without that --fief", 2,
                               next_step="xgw begin --remine --fief ... (if nothing was posted yet)")
            text = idn.spawn_text.read_text(encoding="utf-8")
            url = _show_post(idn, text, idn.spawn_text, idn.root_id, "your root post")
            return human("mined", "reply to your root post with exactly this text, then give me the reply's URL",
                         "xgw finalize --spawn-url <URL of the reply>", who=idn.get("who"), nym=idn.get("nym"),
                         text=text, text_file=str(idn.spawn_text), intent_url=url)
        vere = release.vere_bin(idn.get("release_tag"))               # before any work: `xgw setup` first
        # ---- preflight the root post (stricter than the verifier)
        kind, val = _fetch_wait(_fetcher(mock_dir, base), idn.root_id, until)
        if kind in ("gone", "retry"):
            idn.save()
            raise XgwError("X does not serve the root post yet (%s %s)" % (kind, val), 4,
                           next_step="run the same command again in a minute; check the URL")
        if kind == "junk":
            raise XgwError("X answered something unusable for the root post (%s)" % val, 1,
                           next_step="check the URL; if it is right, X's endpoint may have changed")
        if val["parent"] is not None:
            raise XgwError("that post is a reply; the root must be a new top-level post", 1,
                           next_step="ask the human to post the single word `groundwire` as a new post and give its URL")
        if val["edited"]:
            raise XgwError("that post was edited; an edited post never verifies", 1,
                           next_step="ask the human for a new, unedited root post")
        if not codec.has_groundwire(val["text"]):
            raise XgwError("the root post's text must be exactly the word `groundwire`", 1,
                           next_step="ask the human to post the single word `groundwire` (nothing else) as a new "
                                     "post and give its URL")
        idn.s.update(author_id=str(val["author"]), screen_name=val["handle"])
        idn.save()
        # ---- mine
        dat = codec.make_dat(codec.KELVIN, idn.root_id)
        if args.remine and idn.ring.exists():
            os.replace(idn.ring, idn.secret / ("ring.remined-%d.uw" % int(time.time())))
        mined = None
        for attempt in range(5):
            budget = until - time.time() - 8
            if budget < 2:
                break
            if args.miner == "binary":
                got = miner.mine_binary(release.miner_bin(idn.get("release_tag")), idn.root_id, miner.STAR,
                                        timeout=int(budget))
            else:
                got = miner.mine_python(dat, miner.STAR, budget, workers=min(4, os.cpu_count() or 1))
                if got is None:
                    break
            try:
                mined = (got[0],) + _check_mined(got[0], got[1], dat, vere)
                break
            except _Remine as e:
                say("re-mining: %s" % e)
        if mined is None:
            raise XgwError("mining did not finish in this run (it is a lottery; nothing is lost)", 4,
                           next_step="run the same command again")
        ring, who, nym, pas, ugn, cry = mined
        text = _spawn_text("spawn", nym, ugn, cry, _fief_tuple(fief))
        keys.write_ring(idn.ring, ring)
        paths.write_private(idn.spawn_text, text)
        idn.s.update(who=obphon.num_to_patp(who), nym=nym, pass_hex="0x%x" % pas, dat_hex="0x%x" % dat,
                     fief=fief, stage="mined", life=0, rift=0, events=[])
        idn.save()
        state.set_current(idn.root_id)
        url = _show_post(idn, text, idn.spawn_text, idn.root_id, "your root post")
        return human("mined", "reply to your root post with exactly this text, then give me the reply's URL",
                     "xgw finalize --spawn-url <URL of the reply>", who=idn.get("who"), nym=nym, text=text,
                     text_file=str(idn.spawn_text), intent_url=url)


# ----------------------------------------------------------------------------------------- finalize
def _hoon_agrees(claim, posts, test, proof):
    """Best effort: the Hoon libraries' verdict on the same posts.  True / False / None (could not run)."""
    try:
        import importlib.util
        spec = importlib.util.spec_from_file_location("xgw_evalcheck", str(paths.REPO / "tools" / "evalcheck.py"))
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        return mod.check_chain(claim, posts, test, proof)
    except Exception:
        return None


def _verify_own(idn, args, ring, tip, want_life, want_rift, want_fief, until):
    """Fetch tip -> root and run the verifier with our own claim.  Replies under our own posts change nothing:
    anyone can reply on X, and no rule reads the count."""
    mock_dir, base = _x_source(args, idn)
    who = _who(idn)
    pas = keys.ring_to_pass(ring)
    fetch = _fetcher(mock_dir, base)
    slow = min(until, time.time() + 60)
    posts = []

    def get(pid):
        kind, val = _fetch_wait(fetch, pid, slow)
        if kind == "post":
            posts.append(val)
        return kind, val
    try:
        proof = verify.verify_chain(get, claim=(who, pas), test=bool(idn.get("mock")))
    except verify.ChainError as e:
        tag = e.tag
        if tag in ("gone", "retry"):
            raise XgwError("X does not serve that post yet (%s)" % tag, 4,
                           next_step="run the same command again in a minute; check the URL") from None
        if tag in FLAWS:
            raise XgwError("the thread does not verify: %s (%s)" % (tag, FLAWS[tag]), 1, next_step=RECOVERY,
                           flaw=tag) from None
        raise XgwError("X answered something unusable (%s); nothing was changed" % tag, 1,
                       next_step="run the same command again later; X's endpoint may have changed",
                       flaw=tag) from None
    if proof["who"] != who or proof["pas"] != pas or proof["root"] != idn.root_id \
            or str(proof["author"]) != str(idn.get("author_id")):
        raise XgwError("the verified thread is not this identity's", 1, next_step=RECOVERY)
    if proof["life"] != want_life or proof["rift"] != want_rift:
        raise XgwError("the thread is at life %d rift %d; expected life %d rift %d (was the reply posted under "
                       "the LAST post of the thread?)" % (proof["life"], proof["rift"], want_life, want_rift), 1,
                       next_step=RECOVERY)
    if proof["fief"] != want_fief:
        raise XgwError("the posted text carries a different address than the one chosen", 1, next_step=RECOVERY)
    agree = _hoon_agrees((who, pas), posts, bool(idn.get("mock")), proof)
    if agree is False:
        raise XgwError("the Hoon verifier DISAGREES with this tool about the thread. Nothing was changed", 1,
                       next_step="stop and report this; do not boot")
    if agree is None:
        say("warning: the Hoon cross-check could not run (no eval binary); the Python verifier accepted the thread")
    return proof, pas, agree


def cmd_finalize(args):
    until = _deadline(args)
    idn = state.resolve(args.id)
    try:
        tip = xapi.url_to_id(args.spawn_url)
    except ValueError:
        raise XgwError("--spawn-url is not a post URL", 2) from None
    with idn.lock():
        if idn.at_least("attested") and idn.stage != "revoked":
            if idn.get("events") and int(idn.get("events")[0]) == tip:
                return done(idn.stage, _next(idn), tip=str(tip), life=idn.get("life"), rift=idn.get("rift"))
            raise XgwError("this identity is already finalized with another reply", 1, next_step=_next(idn))
        if idn.stage != "mined":
            raise XgwError("nothing to finalize (stage %s)" % idn.stage, 1, next_step=_next(idn))
        ring = keys.ring_with_xtr(keys.read_ring(idn.ring), tip)
        proof, pas, agree = _verify_own(idn, args, ring, tip, 1, 0, _fief_tuple(idn.get("fief")), until)
        keys.write_ring(idn.ring, ring)
        paths.write_private(idn.boot_feed, keys.make_feed(proof["who"], 0, 1, ring) + "\n")
        idn.s.update(pass_hex="0x%x" % pas, life=1, rift=0, events=[str(tip)], stage="attested")
        idn.save()
        say("the thread verifies: %s at life 1" % idn.get("who"))
        return done("attested", "xgw boot", tip=str(tip), life=1, rift=0, hoon_check=agree)


# ----------------------------------------------------------------------------------------- boot / wait
def cmd_boot(args):
    idn = state.resolve(args.id)
    with idn.lock():
        if idn.stage == "booting" and shipmod.running(idn):
            return done("booting", "xgw wait", pid=shipmod.read_pid(idn))
        if idn.stage not in ("attested", "booting"):
            raise XgwError("nothing to boot (stage %s)" % idn.stage, 1,
                           next_step="xgw start" if idn.at_least("up") else _next(idn))
        if not idn.boot_feed.exists():
            raise XgwError("there is no boot feed for this identity", 1, next_step="xgw finalize --spawn-url <URL>")
        if (idn.pier / ".urb").exists() and idn.stage == "attested":
            raise XgwError("a pier already exists for this identity; a feed boots a NEW pier only", 1,
                           next_step="xgw start (or xgw breach begin if the pier is lost)")
        if idn.pier.exists():                             # a first boot that never came up: keep it, out of the way
            arch = paths.ensure_dir(idn.dir / "archive") / ("pier.failed-%d" % int(time.time()))
            os.replace(idn.pier, arch)
            (arch / "DO-NOT-BOOT").write_text("A first boot that did not finish.  Never boot this directory.\n")
        tag = idn.get("release_tag")
        vere, pill = release.vere_bin(tag), release.pill(tag)
        fief = idn.get("fief")
        if fief:
            if args.ames_port and args.ames_port != fief["port"]:
                raise XgwError("the published address says UDP port %d; the ship must listen there" % fief["port"], 2)
            ames = fief["port"]
        else:
            ames = args.ames_port or idn.get("ames_port") or shipmod.free_udp_port()
        http = shipmod.free_tcp_port(args.http_port or idn.get("http_port") or 8080)
        if idn.get("stub"):
            gateway.stop(idn.get("stub").get("pid"))
        if args.gateway:
            gw_url, stub = args.gateway, None
        else:
            spid, sport = gateway.spawn(idn.dir, idn.gateway_log)
            gw_url, stub = "http://127.0.0.1:%d" % sport, {"pid": spid, "port": sport}
        argv = shipmod.boot_argv(vere, pill, idn.get("who"), http, ames, gw_url, public_http=args.public_http)
        idn.s.update(stage="booting", http_port=http, ames_port=ames, stub=stub,
                     public_http=bool(args.public_http), desk=None)
        idn.save()
        pid = shipmod.start(idn, argv)
        say("started the runtime (pid %d); the first boot takes several minutes" % pid)
        return done("booting", "xgw wait (repeat while it exits 4)", pid=pid)


def cmd_wait(args):
    until = _deadline(args)
    idn = state.resolve(args.id)
    with idn.lock():
        if not idn.at_least("booting") or idn.stage == "revoked":
            raise XgwError("no ship was started for this identity (stage %s)" % idn.stage, 1, next_step=_next(idn))
        if not shipmod.running(idn) and idn.stage != "booting":
            raise XgwError("the ship is not running", 1, next_step="xgw start")
        up = shipmod.wait_up(idn, idn.get("who"), until)
        if not up:
            raise XgwError("the ship is not up yet", 4, next_step="xgw wait (run it again)", up=False)
        if idn.stage == "booting":
            try:
                os.unlink(idn.boot_feed)                  # the feed is single-use; the ring file stays
            except OSError:
                pass
            if idn.get("stub"):
                gateway.stop(idn.get("stub").get("pid"))
            idn.s.update(stage="up", stub=None)
            idn.save()
        say("%s is up" % idn.get("who"))
        return done(idn.stage, _next(idn), up=True)


# ----------------------------------------------------------------------------------------- the agent
def cmd_install_desk(args):
    until = _deadline(args)
    idn = state.resolve(args.id)
    with idn.lock():
        sh = _need_running(idn)
        api = args.api_base
        if idn.get("mock"):
            api = api or (idn.get("desk") or {}).get("api_base") or idn.get("x_base")
            if not api:
                raise XgwError("a mock identity's agent must be pointed at a mock X server", 2,
                               next_step="xgw mock serve --dir D --port P, then xgw install-desk --api-base "
                                         "http://127.0.0.1:P")
        elif api:
            raise XgwError("this is a REAL identity: it refuses --api-base", 2)
        del sh
        res = desk.install(idn, until, api_base=api, say=say)
        idn.s["stage"] = "installed"
        idn.save()
        say("desk %x is installed; Jael is listening; our own thread verifies")
        return done("installed", "xgw status, then xgw url; the human runs `xgw code` themselves",
                    registered=res["registered"], own=res["own"])


def _peer_brief(p):
    return {k: p.get(k) for k in ("ship", "nym", "handle", "name", "status", "attested", "source", "replies",
                                  "life", "rift", "why", "tip", "rival")}


def cmd_status(args):
    idn = state.resolve(args.id)
    run = shipmod.running(idn)
    out = {"who": idn.get("who"), "nym": idn.get("nym"), "life": idn.get("life"), "rift": idn.get("rift"),
           "mock": bool(idn.get("mock")), "running": run, "breach_pending": bool(idn.get("breach")), "state": None}
    if run and idn.at_least("up"):
        try:
            st = shipmod.Ship(idn).scry_json("state", min(30.0, float(args.wait)))
            out["state"] = {"registered": st.get("registered"), "test": st.get("test"),
                            "halt": st.get("halt"), "busy": st.get("busy"), "own": st.get("own"),
                            "peers": len(st.get("ids") or [])}
        except ConnError:
            out["state"] = None
    say("%s  stage %s  %s" % (idn.get("who") or "(not mined)", idn.stage, "running" if run else "not running"))
    if idn.get("breach"):
        say("A BREACH TEXT WAS MADE BUT NOT FINALIZED: if it was posted, run xgw breach finalize --url <URL>")
    return done(idn.stage, _next(idn), **out)


def cmd_url(args):
    idn = state.resolve(args.id)
    port = shipmod.http_port(idn) or idn.get("http_port")
    if not port:
        raise XgwError("the ship has not been booted yet", 1, next_step=_next(idn))
    url = "http://localhost:%d/apps/x" % port
    say(url)
    return done(idn.stage, "the human opens the URL and logs in with the code from `xgw code`", url=url)


def cmd_code(args):
    idn = state.resolve(args.id)
    port = shipmod.http_port(idn) or idn.get("http_port")
    url = "http://localhost:%s/apps/x" % port if port else None
    if not (sys.stdout.isatty() or args.show):
        return human(idn.stage, "run `./xgw code` yourself, in your own terminal: the login code is a secret "
                     "and is only shown to a person", "", url=url)
    code = _conn(lambda: _need_running(idn).code(min(30.0, float(args.wait))))
    if not code:
        raise XgwError("the ship gave no code", 1, next_step="xgw status")
    say("web login code (keep it to yourself):", "", "    " + code, "")
    return done(idn.stage, "open the URL and paste the code", url=url)          # the code is NOT in the result


def cmd_add_peer(args):
    until = _deadline(args)
    idn = state.resolve(args.id)
    try:
        tip = xapi.url_to_id(args.peer)
    except ValueError:
        raise XgwError("give the URL (or the id) of the peer's NEWEST event post", 2) from None
    sh = _need_running(idn)
    path = "add/(scot %%ud %s)" % keys.hoon_ud(tip)      # a bare number is not a path element in Hoon
    cur = _conn(lambda: sh.scry_json(path))
    held = {p.get("ship"): p for p in (_conn(lambda: sh.scry_json("state")).get("ids") or [])}
    if not (isinstance(cur, dict) and cur.get("state") == "pending"):
        _conn(lambda: sh.poke_x("[%%add %s]" % keys.hoon_ud(tip)))
    while True:
        cur = _conn(lambda: sh.scry_json(path))
        if isinstance(cur, dict) and cur.get("state") in ("verified", "failed"):
            break
        if cur is None:                                   # every %add the agent takes is logged at once
            raise XgwError("the agent did not take the add (is its %x desk older than this tool?)", 1,
                           next_step="xgw install-desk, then the same command again")
        if time.time() + 2 >= until:
            raise XgwError("the agent is still walking that thread", 4, next_step="run the same command again")
        time.sleep(2)
    if cur["state"] == "failed":
        why = cur.get("why")
        if why in POLICY:
            raise XgwError("the peer was not added: %s (%s)" % (why, POLICY[why][0]), 1, next_step=POLICY[why][1],
                           why=why, ship=None)
        raise XgwError("the peer's thread did not verify: %s" % why, 1,
                       next_step="check that the URL is the peer's newest event post", why=why, ship=None)
    who = cur.get("ship")
    peer = _conn(lambda: sh.scry_json(_peer_path(_ship_arg(who))))
    peer = peer if isinstance(peer, dict) else {}
    say("added %s" % who)
    # a fork switch (SPEC 7.1): the chain held before is not a prefix of the one held now
    was = held.get(who)
    replaced = bool(was and was.get("tip") not in (peer.get("chain") or []))
    if replaced:
        say("note: this thread has a FORK. The post you gave is on the EARLIER branch, so it REPLACED the chain this "
            "ship held for %s (old tip %s)" % (who, was.get("tip")))
    elif peer.get("rival"):
        say("note: this thread has a fork. This ship follows the EARLIER reply; the later branch (post %s) is ignored"
            % peer.get("rival"))
    return done(idn.stage, "xgw hi %s" % who, ship=who, why=None, tip=peer.get("tip"), rival=peer.get("rival"),
                replaced=replaced)


def cmd_peers(args):
    idn = state.resolve(args.id)
    st = _conn(lambda: _need_running(idn).scry_json("state"))
    peers = [_peer_brief(p) for p in st.get("ids") or []]
    for p in peers:
        say("%s  %s%s%s" % (p["ship"], p["status"], "  attested" if p["attested"] else "",
                              "  fork: the later branch (post %s) is ignored" % p["rival"] if p["rival"] else ""))
    return done(idn.stage, "", peers=peers)


def _peer_cmd(tag):
    def run(args):
        idn = state.resolve(args.id)
        who = _ship_arg(args.ship)
        sh = _need_running(idn)
        if _conn(lambda: sh.scry_json(_peer_path(who))) is None:
            raise XgwError("%s is not a known peer" % who, 1, next_step="xgw peers")
        _conn(lambda: sh.poke_x("[%%%s %s]" % (tag, who)))
        peer = _conn(lambda: sh.scry_json(_peer_path(who))) or {}
        if tag == "forget" and peer.get("status") != "forgot":
            raise XgwError("the agent did not forget %s" % who, 1, next_step="xgw peers")
        return done(idn.stage, "xgw peers" if tag == "recheck" else "", peer=_peer_brief(peer))
    return run


def cmd_hi(args):
    idn = state.resolve(args.id)
    who = _ship_arg(args.ship)
    sh = _need_running(idn)
    try:
        sh.hi(who, 60)
    except GoofError:
        raise XgwError("%s did not answer within 60 s (each side must have verified the other, and one of "
                       "you needs a published address)" % who, 1, next_step="xgw peers") from None
    except ConnError as e:
        raise XgwError("the ship did not answer (%s)" % e, 4, next_step="run the same command again") from None
    say("%s answered" % who)
    return done(idn.stage, "", ship=who)


# ----------------------------------------------------------------------------------------- stop / start
def cmd_stop(args):
    idn = state.resolve(args.id)
    with idn.lock():
        if not shipmod.stop(idn, 30):
            raise XgwError("the runtime did not stop", 1, next_step="xgw stop (again)")
        if idn.get("stub"):
            gateway.stop(idn.get("stub").get("pid"))
    return done(idn.stage, "xgw start", running=False)


def _start(idn):
    if not idn.at_least("up") or idn.stage == "revoked":
        raise XgwError("this identity has no booted pier (stage %s)" % idn.stage, 1, next_step=_next(idn))
    if not (idn.pier / ".urb").exists():
        raise XgwError("the pier is gone", 1, next_step="xgw breach begin (a lost pier needs a new key event)")
    if shipmod.running(idn):
        return shipmod.read_pid(idn)
    argv = shipmod.restart_argv(release.vere_bin(idn.get("release_tag")), idn.get("http_port"),
                                idn.get("ames_port"), public_http=bool(idn.get("public_http")))
    return shipmod.start(idn, argv)


def cmd_start(args):
    idn = state.resolve(args.id)
    with idn.lock():
        pid = _start(idn)
    return done(idn.stage, "xgw wait", pid=pid, running=True)


def cmd_restart(args):
    idn = state.resolve(args.id)
    with idn.lock():
        if not shipmod.stop(idn, 30):
            raise XgwError("the runtime did not stop", 1, next_step="xgw stop")
        pid = _start(idn)
    return done(idn.stage, "xgw wait", pid=pid, running=True)


# ----------------------------------------------------------------------------------------- breach / revoke
def cmd_breach_begin(args):
    idn = state.resolve(args.id)
    if args.fief and not args.publish_ip_ok:
        raise XgwError("--fief publishes this machine's IP address next to the X handle; add --publish-ip-ok "
                       "only if the human said yes", 2)
    if args.fief and args.no_fief:
        raise XgwError("--fief and --no-fief exclude each other", 2)
    with idn.lock():
        if not idn.at_least("attested") or idn.stage == "revoked" or not idn.get("events"):
            raise XgwError("there is nothing to breach yet (stage %s)" % idn.stage, 1, next_step=_next(idn))
        _x_source(args, idn)
        new_life = idn.get("life") + 1
        path = idn.breach_text(new_life)
        last = int(idn.get("events")[-1])
        pend = idn.get("breach")
        if not (pend and idn.ring_next.exists() and path.exists()):
            fief = None if args.no_fief else (_parse_fief(args.fief, bool(idn.get("mock"))) if args.fief
                                              else idn.get("fief"))
            ring = keys.read_ring(idn.ring)
            sgn, _, dat, _ = keys.ring_parts(ring)
            nxt = keys.make_ring(sgn, keys.new_seed(), dat, 0)
            pas = keys.ring_to_pass(nxt)
            ugn, cry = codec.split_pass(pas)[:2]
            who = _who(idn)
            if codec.fig(ugn, dat) != who or \
                    miner.kernel_name(release.vere_bin(idn.get("release_tag")), pas) != who:
                raise XgwError("internal: the new key does not keep the name. Nothing was written", 1)
            text = _spawn_text("breach", idn.get("nym"), ugn, cry, _fief_tuple(fief))
            keys.write_ring(idn.ring_next, nxt)
            paths.write_private(path, text)
            idn.s["breach"] = {"life": new_life, "fief": fief, "reply_to": str(last), "text_file": str(path)}
            idn.save()
        text = path.read_text(encoding="utf-8")
        url = _show_post(idn, text, path, last, "the LAST post of your thread")
        say("Posting this is irreversible: the running ship's local data is abandoned and a new pier is booted.")
        return human(idn.stage, "reply to the LAST post of your thread with exactly this text, then give me "
                     "the reply's URL. Posting it abandons the current ship's local data",
                     "xgw breach finalize --url <URL of the reply>", text=text, text_file=str(path), intent_url=url)


def cmd_breach_finalize(args):
    until = _deadline(args)
    idn = state.resolve(args.id)
    try:
        tip = xapi.url_to_id(args.url)
    except ValueError:
        raise XgwError("--url is not a post URL", 2) from None
    with idn.lock():
        pend = idn.get("breach")
        if not pend or not idn.ring_next.exists():
            raise XgwError("no breach is pending", 1, next_step="xgw breach begin")
        old_life, old_rift = idn.get("life"), idn.get("rift")
        ring = keys.ring_with_xtr(keys.read_ring(idn.ring_next), tip)
        proof, pas, agree = _verify_own(idn, args, ring, tip, old_life + 1, old_rift + 1,
                                        _fief_tuple(pend.get("fief")), until)
        if not shipmod.stop(idn, 30):
            raise XgwError("the old ship did not stop; nothing was changed", 1, next_step="xgw stop")
        if idn.get("stub"):
            gateway.stop(idn.get("stub").get("pid"))
        if idn.pier.exists():
            arch = paths.ensure_dir(idn.dir / "archive") / ("pier.life%d" % old_life)
            n = 1
            while arch.exists():
                n += 1
                arch = idn.dir / "archive" / ("pier.life%d.%d" % (old_life, n))
            os.replace(idn.pier, arch)
            (arch / "DO-NOT-BOOT").write_text("This pier belongs to a superseded life of the identity.\n"
                                              "Booting it again breaks the identity for every peer.\n")
        os.replace(idn.ring, idn.ring_life(old_life))               # rings are never deleted
        keys.write_ring(idn.ring, ring)
        os.unlink(idn.ring_next)
        paths.write_private(idn.boot_feed, keys.make_feed(proof["who"], old_rift + 1, old_life + 1, ring) + "\n")
        idn.s.update(pass_hex="0x%x" % pas, life=old_life + 1, rift=old_rift + 1,
                     events=list(idn.get("events")) + [str(tip)], fief=pend.get("fief"), stage="attested",
                     breach=None, desk=None, stub=None)
        idn.save()
        say("the breach verifies: %s is now at life %d, rift %d" % (idn.get("who"), old_life + 1, old_rift + 1))
        return done("attested", "xgw boot", tip=str(tip), life=old_life + 1, rift=old_rift + 1, hoon_check=agree)


def cmd_revoke(args):
    idn = state.resolve(args.id)
    with idn.lock():
        if idn.stage != "revoked":
            idn.s["revoked_from"] = idn.stage
            idn.s["stage"] = "revoked"
            idn.save()
    root = "https://x.com/i/status/%d" % idn.root_id
    say("To revoke this identity, the human deletes the ROOT post of the thread:", "    " + root, "",
        "Nothing else revokes a leaked ring: a new key event does not stop the old key from signing.",
        "After the root is deleted, new verifiers refuse the identity at once and verifiers that already",
        "hold it withdraw it after three checks spread over 24 hours. This cannot be undone.")
    return human("revoked", "delete the ROOT post of the thread on X (%s). That is the only kill switch" % root,
                 "xgw stop", root_url=root)


# ----------------------------------------------------------------------------------------- mock / selftest
def _mock_dir(args):
    d = args.dir or os.environ.get("XGW_MOCK_DIR")
    if not d:
        raise XgwError("give --dir D (the directory of mock posts)", 2)
    return d


def cmd_mock(args):
    if not args.mock_cmd:
        raise XgwError("usage: xgw mock post | rm | tombstone | edit | set-replies | serve", 2, next_step="xgw --help")
    try:
        if args.mock_cmd == "serve":
            d = _mock_dir(args)
            os.makedirs(d, exist_ok=True)
            srv = mock.make_server(d, args.port, verbose=True)
            _emit(True, "serving", "point the agent at it: xgw install-desk --api-base http://127.0.0.1:%d"
                  % srv.server_address[1], port=srv.server_address[1], dir=os.path.abspath(d))
            try:
                srv.serve_forever()
            except KeyboardInterrupt:
                pass
            finally:
                srv.server_close()
            return None
        d = _mock_dir(args)
        if args.mock_cmd == "post":
            if (args.text is None) == (args.text_file is None):
                raise XgwError("give exactly one of --text and --text-file", 2)
            text = args.text
            if text is None:
                with open(args.text_file, "r", encoding="utf-8") as fh:
                    text = fh.read()
            reply = xapi.url_to_id(args.reply_to) if args.reply_to else None
            pid = mock.post(d, args.author_id, args.handle, text, reply_to=reply)
            url = mock.fake_url(args.handle, pid)
            say(str(pid), url)
            return done("mock", "", id=str(pid), url=url)
        pid = xapi.url_to_id(args.post)
        if args.mock_cmd == "rm":
            mock.rm(d, pid)
        elif args.mock_cmd == "tombstone":
            mock.tombstone(d, pid)
        elif args.mock_cmd == "edit":
            mock.edit(d, pid)
        elif args.mock_cmd == "set-replies":
            mock.set_replies(d, pid, args.count)
        return done("mock", "", id=str(pid))
    except (mock.MockError, ValueError, OSError) as e:
        raise XgwError("mock: %s" % (e if isinstance(e, mock.MockError) else e.__class__.__name__), 1) from None


def cmd_selftest(args):
    import subprocess
    env = dict(os.environ)
    env["PYTHONPATH"] = str(paths.REPO / "tools")
    env.pop("XGW_HOME", None)
    r = subprocess.run([sys.executable, "-m", "unittest", "discover", "-s", "tests", "-t", "."],
                       cwd=str(paths.REPO), env=env, stdin=subprocess.DEVNULL, capture_output=True, text=True)
    tail = (r.stderr or "").strip().splitlines()[-3:]
    say(*tail)
    py_ok = r.returncode == 0
    hoon = None
    ev = paths.REPO / "tools" / "evalcheck.py"
    if ev.exists():
        e = subprocess.run([sys.executable, str(ev)], cwd=str(paths.REPO), env=env, stdin=subprocess.DEVNULL,
                           capture_output=True, text=True)
        say(*(e.stdout or "").strip().splitlines()[-2:])
        hoon = {0: True, 77: None}.get(e.returncode, False)
    ok = py_ok and hoon is not False
    if hoon is None:
        say("warning: the Hoon vectors were not run (no eval binary found)")
    return (0 if ok else 1, dict(ok=ok, stage="selftest", next_step="" if ok else "read the failures above",
                                 error=None if ok else "tests failed", python=py_ok, hoon=hoon))


# ----------------------------------------------------------------------------------------- argv
def build_parser():
    ap = _Parser(prog="xgw", description="Groundwire comets backed by a thread on X.")
    sub = ap.add_subparsers(dest="cmd", parser_class=_Parser)

    def cmd(name, fn, help_):
        p = sub.add_parser(name, help=help_)
        p.set_defaults(fn=fn)
        p.add_argument("--id", default="current", help="root post id of the identity (default: current)")
        p.add_argument("--wait", type=float, default=75.0, help="seconds this command may take (default 75)")
        p.add_argument("--mock-x", metavar="DIR", help="read posts from DIR instead of X (mock identities only)")
        return p

    p = cmd("doctor", cmd_doctor, "check this machine")
    p.add_argument("--no-network", action="store_true")
    p = cmd("setup", cmd_setup, "download the pinned release and check its sha256")
    p.add_argument("--tag")
    p.add_argument("--sha256")
    p = cmd("begin", cmd_begin, "preflight the root post, mine the name, print the spawn text")
    p.add_argument("--root-url")
    p.add_argument("--fief", metavar="IP:PORT")
    p.add_argument("--publish-ip-ok", action="store_true")
    p.add_argument("--miner", choices=("python", "binary"), default="python")
    p.add_argument("--remine", action="store_true")
    p = cmd("finalize", cmd_finalize, "verify the posted spawn reply and make the boot feed")
    p.add_argument("--spawn-url", required=True)
    p = cmd("boot", cmd_boot, "start the ship for the first time")
    p.add_argument("--http-port", type=int)
    p.add_argument("--ames-port", type=int)
    p.add_argument("--public-http", action="store_true")
    p.add_argument("--gateway", metavar="URL")
    cmd("wait", cmd_wait, "wait until the ship answers")
    p = cmd("install-desk", cmd_install_desk, "install the desk and check every step's effect")
    p.add_argument("--api-base", metavar="URL")
    cmd("status", cmd_status, "stage, process and agent summary")
    cmd("url", cmd_url, "the UI address")
    p = cmd("code", cmd_code, "the web login code (the HUMAN runs this)")
    p.add_argument("--show", action="store_true", help=argparse.SUPPRESS)
    p = cmd("add-peer", cmd_add_peer, "add a peer by the URL of its newest event post")
    p.add_argument("peer", metavar="URL|ID")
    cmd("peers", cmd_peers, "list peers")
    for name in ("recheck", "forget"):
        p = cmd(name, _peer_cmd(name), name + " a peer")
        p.add_argument("ship")
    p = cmd("hi", cmd_hi, "say hi to a peer")
    p.add_argument("ship")
    cmd("stop", cmd_stop, "stop the ship")
    cmd("start", cmd_start, "start the ship")
    cmd("restart", cmd_restart, "restart the ship")
    p = cmd("breach", None, "new messaging key and a new pier: begin | finalize")
    bs = p.add_subparsers(dest="breach_cmd", parser_class=_Parser)
    for name, fn in (("begin", cmd_breach_begin), ("finalize", cmd_breach_finalize)):
        q = bs.add_parser(name)
        q.set_defaults(fn=fn)
        q.add_argument("--id", default="current")
        q.add_argument("--wait", type=float, default=75.0)
        q.add_argument("--mock-x", metavar="DIR")
        if name == "begin":
            q.add_argument("--fief", metavar="IP:PORT")
            q.add_argument("--publish-ip-ok", action="store_true")
            q.add_argument("--no-fief", action="store_true")
        else:
            q.add_argument("--url", required=True)
    cmd("revoke", cmd_revoke, "print the kill-switch instructions")
    p = cmd("mock", cmd_mock, "a mock X: post | rm | tombstone | edit | set-replies | serve")
    ms = p.add_subparsers(dest="mock_cmd", parser_class=_Parser)
    q = ms.add_parser("post")
    q.add_argument("--dir")
    q.add_argument("--author-id", type=int, required=True)
    q.add_argument("--handle", required=True)
    q.add_argument("--reply-to", metavar="ID")
    q.add_argument("--text")
    q.add_argument("--text-file")
    for name in ("rm", "tombstone", "edit"):
        q = ms.add_parser(name)
        q.add_argument("post", metavar="ID")
        q.add_argument("--dir")
    q = ms.add_parser("set-replies")
    q.add_argument("post", metavar="ID")
    q.add_argument("count", type=int, metavar="N")
    q.add_argument("--dir")
    q = ms.add_parser("serve")
    q.add_argument("--dir")
    q.add_argument("--port", type=int, default=8787)
    cmd("selftest", cmd_selftest, "unit tests and the Hoon vectors")
    return ap


def main(argv=None):
    stage = ""
    try:
        ap = build_parser()
        args = ap.parse_args(sys.argv[1:] if argv is None else argv)
        fn = getattr(args, "fn", None)
        if fn is None:
            sub = {"breach": "begin | finalize", "mock": "post | rm | tombstone | edit | set-replies | serve"}
            raise XgwError("usage: xgw %s" % ("%s %s" % (args.cmd, sub[args.cmd]) if args.cmd in sub
                                                else "<command> (see xgw --help)"), 2, next_step="xgw --help")
        res = fn(args)
        if res is None:
            return 0
        code, fields = res
        _emit(**fields)
        return code
    except XgwError as e:
        try:
            stage = state.resolve(getattr(locals().get("args"), "id", "current")).stage
        except Exception:
            stage = ""
        say("error: %s" % e.error)
        extra = dict(e.extra)
        extra.pop("ok", None)
        _emit(False, extra.pop("stage", stage), e.next_step, e.human_action, e.error, **extra)
        return e.code
    except KeyboardInterrupt:
        _emit(False, stage, "run the same command again", None, "interrupted")
        return 1
    except Exception as e:                                # never print the message: it can quote a value
        tb = traceback.extract_tb(e.__traceback__)
        where = "%s:%d" % (os.path.basename(tb[-1].filename), tb[-1].lineno) if tb else "?"
        msg = "internal error: %s at %s" % (e.__class__.__name__, where)
        say("error: " + msg)
        _emit(False, stage, "report this", None, msg)
        return 1
