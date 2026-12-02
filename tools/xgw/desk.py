"""Installing the %x desk over conn.sock, checking the EFFECT of every step (CONTRACT 5.4).

An ack on a %kiln-* poke says the poke arrived, not that anything happened; each step here is followed by a
read of the thing it was meant to change, and every step is skipped when its effect is already there, so the
command can be run again after exit 4.  Never used on a shared ship.
"""
import hashlib
import os
import shutil
import subprocess
import time
import urllib.error
import urllib.request
from pathlib import Path

from . import paths
from . import ship as shipmod
from .connsock import ConnError, GoofError
from .paths import XgwError

DESK = "x"
INSTALL_LIMIT = 180           # seconds for the agent to start after %kiln-install
REGISTER_LIMIT = 30           # seconds for Jael's watch after the agent runs
COMMIT_LIMIT = 600            # seconds for Clay to take the commit
API_BASE_OK = ("http://127.0.0.1:", "http://localhost:")


def dist_dir():
    return paths.REPO / "dist-x"


def check_marks(dist):
    """Every file needs an extension, and every extension a mar/<ext>.hoon in the SAME tree: a markless
    file makes Clay drop the whole commit without a word.  Returns the list of problems."""
    dist = Path(dist)
    bad = []
    files = [p for p in sorted(dist.rglob("*")) if p.is_file()]
    if not files:
        return ["%s is empty" % dist]
    for p in files:
        rel = p.relative_to(dist).as_posix()
        name = p.name
        if name.startswith("."):
            bad.append("hidden file %s" % rel)
        elif "." not in name:
            bad.append("%s has no extension" % rel)
        elif name.endswith(".md") or name.startswith("LICENSE") or name == "desk.ship":
            bad.append("%s must not be inside the desk" % rel)
        elif not (dist / "mar" / (name.rsplit(".", 1)[1] + ".hoon")).is_file():
            bad.append("%s: no mar/%s.hoon" % (rel, name.rsplit(".", 1)[1]))
    for need in ("sys.kelvin", "desk.bill", "app/x.hoon"):
        if not (dist / need).is_file():
            bad.append("%s is missing" % need)
    return bad


def manifest(dist):
    """One digest over every path and content of the tree."""
    dist = Path(dist)
    h = hashlib.sha256()
    for p in sorted(q for q in dist.rglob("*") if q.is_file()):
        h.update(p.relative_to(dist).as_posix().encode() + b"\0")
        h.update(hashlib.sha256(p.read_bytes()).digest())
    return h.hexdigest()


def ensure_dist():
    d = dist_dir()
    if not d.is_dir():
        if (paths.REPO / "Makefile").exists():
            r = subprocess.run(["make", "-C", str(paths.REPO), "dist"], stdin=subprocess.DEVNULL,
                               capture_output=True, text=True, timeout=120)
            if r.returncode != 0:
                raise XgwError("`make dist` failed: " + " | ".join((r.stderr or r.stdout).strip().splitlines()[-4:]),
                               1, next_step="fix the desk, then xgw install-desk")
        if not d.is_dir():
            raise XgwError("dist-x/ does not exist", 1, next_step="make dist, then xgw install-desk")
    bad = check_marks(d)
    if bad:
        raise XgwError("dist-x/ would be dropped by Clay: " + "; ".join(bad[:6]), 1,
                       next_step="make dist, then xgw install-desk")
    return d


def replace_mount(mount, dist):
    """Empty the mount directory, then copy the tree in."""
    mount = Path(mount)
    for entry in list(mount.iterdir()):
        if entry.is_dir() and not entry.is_symlink():
            shutil.rmtree(entry)
        else:
            entry.unlink()
    for p in sorted(q for q in Path(dist).rglob("*") if q.is_file()):
        out = mount / p.relative_to(dist)
        out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(p, out)


def _not_yet(what, step):
    return XgwError("not finished: %s" % what, 4, next_step="xgw install-desk (run it again)", step=step)


def _poll(fn, deadline, every=2.0):
    """fn() until it is true or the deadline passes.  conn errors count as 'not yet'."""
    while True:
        try:
            v = fn()
            if v:
                return v
        except ConnError:
            pass
        if time.time() + every >= deadline:
            return None
        time.sleep(every)


def install(idn, deadline, api_base=None, dist=None, say=lambda s: None):
    """Run steps 0-8 of CONTRACT 5.4 until done or `deadline` (then XgwError code 4).  Returns
    {"registered": True, "own": {...}, "steps": [...]}; raises XgwError (1) when a step's effect is wrong."""
    sh = shipmod.Ship(idn)
    who = idn.get("who")
    mem = dict(idn.get("desk") or {})
    done = []

    def left(cap=60.0):
        return max(2.0, min(cap, deadline - time.time()))

    def remember(**kw):
        mem.update(kw)
        idn.s["desk"] = mem
        idn.save()

    try:
        # 0. the kernel and the ship are the ones we expect
        zuse = sh.zuse(left())
        if zuse != 408:
            raise XgwError("this ship's kernel is zuse %s; the %%x desk targets 408" % zuse, 1)
        our = sh.our(left())
        if our != who:
            raise XgwError("the running ship is %s, not %s" % (our, who), 1)
        done.append("kernel")

        dist = Path(dist) if dist else ensure_dist()
        bad = check_marks(dist)
        if bad:
            raise XgwError("the desk tree would be dropped by Clay: " + "; ".join(bad[:6]), 1)
        digest = manifest(dist)

        # 1. the desk exists
        if DESK not in sh.desks(left()):
            say("creating desk %x")
            sh.poke("hood", "kiln-merge", "!>([%x our %base [%da now] %init])", left(120))
            if not _poll(lambda: DESK in sh.desks(left()), deadline):
                raise _not_yet("desk %x has not appeared", "merge")
        done.append("merge")

        # 2. it is mounted
        mount = idn.pier / DESK
        if not (mount / "sys.kelvin").exists():
            say("mounting %x")
            sh.poke("hood", "kiln-mount", "!>([(en-beam [[our %x [%da now]] /]) %x])", left(120))
            if not _poll(lambda: (mount / "sys.kelvin").exists(), deadline):
                raise _not_yet("the mount directory has not appeared", "mount")
        done.append("mount")

        # 3 + 4. our tree is committed (the aeon moved)
        if mem.get("committed") != digest:
            replace_mount(mount, dist)
            pend = mem.get("pending") or {}
            if pend.get("sha") != digest:
                pend = {"sha": digest, "aeon": sh.aeon(DESK, left()), "poked": False, "at": time.time()}
                remember(pending=pend)
            if not pend.get("poked"):
                say("committing %x")
                sh.poke("hood", "kiln-commit", "!>([%x %.n])", left(120))
                pend["poked"] = True
                remember(pending=pend)
            if not _poll(lambda: sh.aeon(DESK, left()) > pend["aeon"], deadline):
                if time.time() - pend["at"] > COMMIT_LIMIT:
                    remember(pending=None)
                    raise XgwError("Clay took no commit (the desk revision did not move). Build or mark errors "
                                   "are in vere.log: " + " | ".join(shipmod.log_tail(idn, 8)), 1)
                raise _not_yet("Clay has not taken the commit yet", "commit")
            remember(committed=digest, pending=None, running_at=None, install_at=None)
        done.append("commit")

        # 5. the agent runs
        if not sh.agent_running(DESK, left()):
            if not mem.get("install_at"):
                say("starting agent %x")
                sh.poke("hood", "kiln-install", "!>([%x our %x])", left(120))
                remember(install_at=time.time())
            if not _poll(lambda: sh.agent_running(DESK, left()), deadline):
                if time.time() - mem["install_at"] > INSTALL_LIMIT:
                    raise XgwError("agent %x did not start. Build errors are in vere.log: "
                                   + " | ".join(shipmod.log_tail(idn, 8)), 1)
                raise _not_yet("agent %x is not running yet", "install")
        if not mem.get("running_at"):
            remember(running_at=time.time())
        done.append("install")

        # between 5 and 6, mock identities only: point the agent at the mock X
        if api_base is not None and mem.get("api_base") != api_base:
            if not idn.get("mock"):
                raise XgwError("--api-base is for mock identities only", 2)
            if not api_base.startswith(API_BASE_OK) or len(api_base.encode()) > 128 or "'" in api_base \
                    or "\\" in api_base or any(ord(c) < 0x21 or ord(c) > 0x7e for c in api_base):
                raise XgwError("--api-base must be http://127.0.0.1:<port> or http://localhost:<port>", 2)
            sh.poke_x("[%%api-base '%s']" % api_base, left(120))
            st = sh.scry_json("state", left())
            if st.get("base") != api_base or not st.get("test"):
                raise XgwError("the agent did not enter test mode", 1)
            remember(api_base=api_base)
            done.append("api-base")

        # 6. Jael is listening (also the live gate for sap.bowl == /jael)
        if not _poll(lambda: sh.scry_loob("registered", left()), min(deadline, mem["running_at"] + REGISTER_LIMIT + 2)):
            if time.time() - mem["running_at"] > REGISTER_LIMIT:
                raise XgwError("Jael's watch was refused: the agent runs but is not registered as the %x "
                               "domain verifier", 1, next_step="stop; report this with vere.log")
            raise _not_yet("the agent is not registered with Jael yet", "registered")
        done.append("registered")

        # 7. our own chain verified, and it matches both state.json and Jael
        own = sh.scry_json("own", left())
        state = own.get("state")
        if state == "pending":
            raise _not_yet("the agent is still walking our own thread", "own")
        if state != "verified":
            raise XgwError("the agent could not verify our own thread: %s" % (own.get("why") or state), 1,
                           next_step="xgw status", own=own)
        if own.get("life") != idn.get("life") or own.get("rift") != idn.get("rift"):
            raise XgwError("the agent reads life %s rift %s from the thread; this identity is at life %s rift %s"
                           % (own.get("life"), own.get("rift"), idn.get("life"), idn.get("rift")), 1, own=own)
        if own.get("match") is not True:
            raise XgwError("the thread's life/rift differ from Jael's (jael life %s rift %s): the ship was booted "
                           "from the wrong feed" % (own.get("jael_life"), own.get("jael_rift")), 1, own=own)
        done.append("own")

        # 8. the UI answers
        port = shipmod.http_port(idn)
        if port is None:
            raise _not_yet("the web server has not written its port yet", "http")
        status = http_status("http://127.0.0.1:%d/apps/x" % port)
        if status not in (200, 301, 302, 303, 307, 308):
            raise XgwError("GET /apps/x answered %s" % status, 1, next_step="xgw status")
        done.append("http")
    except GoofError as e:
        raise XgwError("the ship refused a step after %r: %s" % (done[-1] if done else "start", e), 1,
                       next_step="xgw status") from None
    except ConnError:
        raise _not_yet("the ship did not answer in time", done[-1] if done else "start") from None
    return {"registered": True, "own": own, "steps": done}


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


def http_status(url, timeout=15):
    try:
        with urllib.request.build_opener(_NoRedirect).open(urllib.request.Request(url), timeout=timeout) as r:
            return r.status
    except urllib.error.HTTPError as e:
        e.close()
        return e.code
    except Exception:
        return None
