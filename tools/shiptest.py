#!/usr/bin/env python3
"""shiptest.py -- drive a THROWAWAY fake ship for the %x desk: commit dist-x/, run the Hoon tests, evaluate
strands.  Developer tooling for docs/TESTING.md; `xgw` never calls it.

    shiptest.py --pier P up
    shiptest.py --pier P eval '<strand body>'            (our and now are bound; must end in (pure:m !>(..)))
    shiptest.py --pier P show '<hoon expression>'        prints the expression's pretty-printed value
    shiptest.py --pier P commit [DIST]                   desk %x: create, mount, replace, commit, CHECK the aeon
    shiptest.py --pier P --session S dojo '<line>' [--settle N]
    shiptest.py --pier P --session S test [/=x=/tests/...]   honest tally: OK / FAILED / CRASHED / (build)

The conn.sock client is tools/xgw/connsock.py.  `dojo` and `test` type into a tmux session whose pane is the
ship (started with `tmux pipe-pane` into <pier>.transcript), because test results are printed, not returned.
The tally rules are those of groundwire ops/gwtest.py: a crash or a file that does not build is never
counted as a pass, and an empty transcript is not success.

Never point this at a ship you care about, and never at a shared one.
"""
import argparse
import hashlib
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from xgw import noun as N                                   # noqa: E402
from xgw.connsock import ConnError, GoofError               # noqa: E402
from xgw.ship import Ship                                   # noqa: E402

REPO = Path(__file__).resolve().parent.parent
FORBIDDEN_SESSIONS = {"gwtest"}
FORBIDDEN_PIER_PARTS = {"gwtest-zod"}
_ANSI = re.compile(r"\x1b\[[0-9;?]*[a-zA-Z]|\x1b[=>78MD]|\x1b\][^\x07]*\x07")
_RESULT = re.compile(r"\b(OK|FAILED|CRASHED)\s+(/\S*)")
_BUILT = re.compile(r"\bbuilt\s+(/\S*)")
_VERDICT = re.compile(r"\bok=%\.([yn])\b")


class Idn:
    def __init__(self, pier):
        self.pier = Path(pier).resolve()


def clean(raw):
    txt = _ANSI.sub("", raw.decode("utf8", errors="replace")).replace("\r\n", "\n").replace("\r", "\n")
    return [re.sub(r"^(?:~[a-z-]+:dojo>\s*)+", "", l).rstrip() for l in txt.split("\n")]


def tmux(*args):
    r = subprocess.run(["tmux", *args], capture_output=True, text=True)
    if r.returncode:
        raise SystemExit("tmux %s: %s" % (" ".join(args), r.stderr.strip()))
    return r.stdout


def transcript(pier):
    p = Path(str(pier) + ".transcript")
    if not p.exists():
        raise SystemExit("no transcript at %s (start the ship under tmux with pipe-pane)" % p)
    return p


def send(session, line):
    tmux("send-keys", "-t", session, "-l", "--", line)
    tmux("send-keys", "-t", session, "Enter")


def show(sh, expr, timeout=120.0):
    r = sh.khan("(pure:m !>((crip (zing (join \"\\0a\" (wash [0 160] >%s<))))))" % expr, timeout)
    return N.text_of(r)


def cmd_up(a, sh):
    end = time.time() + a.timeout
    while time.time() < end:
        if sh.conn().alive() and sh.answers(20.0):
            print("up: our=%s zuse=%s" % (sh.our(), sh.zuse()))
            return 0
        time.sleep(3)
    print("not up after %ss" % a.timeout)
    return 1


def cmd_eval(a, sh):
    r = sh.khan(a.body, a.timeout)
    try:
        print(N.text_of(r))
    except ValueError:
        print(repr(r))                                      # not text: show the raw noun
    return 0


def cmd_show(a, sh):
    print(show(sh, a.expr, a.timeout))
    return 0


def cmd_commit(a, sh):
    dist = Path(a.dist).resolve() if a.dist else REPO / "dist-x"
    if not (dist / "sys.kelvin").is_file():
        raise SystemExit("%s is not a desk tree (run `make dist`)" % dist)
    desk = "x"
    if desk not in sh.desks():
        sh.poke("hood", "kiln-merge", "!>([%x our %base [%da now] %init])", 120)
        for _ in range(60):
            if desk in sh.desks():
                break
            time.sleep(1)
        else:
            raise SystemExit("desk %x never appeared")
        print("created desk %x")
    mount = sh.pier / desk
    if not (mount / "sys.kelvin").exists():
        sh.poke("hood", "kiln-mount", "!>([(en-beam [[our %x [%da now]] /]) %x])", 120)
        for _ in range(60):
            if (mount / "sys.kelvin").exists():
                break
            time.sleep(1)
        else:
            raise SystemExit("%s never appeared" % mount)
        time.sleep(2)
    for child in list(mount.iterdir()):
        shutil.rmtree(child) if child.is_dir() else child.unlink()
    n = 0
    for p in sorted(q for q in dist.rglob("*") if q.is_file()):
        out = mount / p.relative_to(dist)
        out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(p, out)
        n += 1
    before = sh.aeon(desk)
    # the tree and revision of the last commit Clay TOOK, so that committing the same tree again (which
    # moves no revision) is not reported as a refused commit
    digest = hashlib.sha256()
    for p in sorted(q for q in dist.rglob("*") if q.is_file()):
        digest.update(p.relative_to(dist).as_posix().encode() + b"\0" + hashlib.sha256(p.read_bytes()).digest())
    digest = digest.hexdigest()
    memo = Path(str(sh.pier) + ".last-commit")
    last = memo.read_text().split() if memo.exists() else []
    sh.poke("hood", "kiln-commit", "!>([%x %.n])", a.timeout)
    if last == [digest, str(before)]:
        print("%%x already holds this tree at revision %d (mount re-synced, nothing to commit)" % before)
        return 0
    end = time.time() + a.timeout
    after = before
    while time.time() < end:
        try:
            after = sh.aeon(desk, 60)
        except ConnError:
            after = before
        if after > before:
            break
        time.sleep(2)
    if after <= before:
        print("ERROR: %%x is still at revision %d: Clay did NOT take this commit (or nothing changed)" % before)
        return 1
    memo.write_text("%s %d\n" % (digest, after))
    print("committed %d files from %s: %%x revision %d -> %d" % (n, dist, before, after))
    return 0


def need_session(a):
    if not a.session:
        raise SystemExit("--session is required for this command")
    if a.session in FORBIDDEN_SESSIONS:
        raise SystemExit("refusing to type into tmux session %r" % a.session)


def cmd_dojo(a, sh):
    need_session(a)
    log = transcript(sh.pier)
    at = log.stat().st_size
    send(a.session, a.line)
    time.sleep(a.settle)
    with log.open("rb") as f:
        f.seek(at)
        for l in clean(f.read()):
            if l.strip():
                print(l)
    return 0


def cmd_test(a, sh):
    need_session(a)
    log = transcript(sh.pier)
    at = log.stat().st_size
    paths = a.paths or ["/=x=/tests"]
    # the thread's argument is a LIST of paths; several bare paths would be a tuple and crash it
    arg = paths[0] if len(paths) == 1 else "~[" + " ".join(paths) + "]"
    send(a.session, "-test " + arg)
    end = time.time() + a.timeout
    while time.time() < end:
        time.sleep(3)
        with log.open("rb") as f:
            f.seek(at)
            lines = clean(f.read())
        verdict = None
        for l in lines:
            m = _VERDICT.search(l)
            if m:
                verdict = m.group(1)
        if verdict or any("thread failed" in l or "thread-fail" in l for l in lines):
            return tally(lines, verdict, a.verbose)
    print("-test did not finish in %ss" % a.timeout)
    return 2


def tally(lines, verdict, verbose):
    seen, ok, failed, crashed, nobuild, built = set(), [], [], [], [], []
    for i, line in enumerate(lines):
        for m in _BUILT.finditer(line):
            if m.group(1) not in built:
                built.append(m.group(1))
        for m in _RESULT.finditer(line):
            kind, path = m.group(1), m.group(2)
            if kind == "FAILED" and "(build)" in line[m.end():m.end() + 10]:
                key, bucket = ("build", path), nobuild
            else:
                key, bucket = (kind, path), {"OK": ok, "FAILED": failed, "CRASHED": crashed}[kind]
            if key in seen:
                continue
            seen.add(key)
            bucket.append(path)
    if verbose or failed or crashed or nobuild or verdict != "y":
        for l in lines:
            if l.strip() and not _RESULT.search(l) or re.search(r"\b(FAILED|CRASHED)\b", l):
                print("    | " + l)
    for p in nobuild:
        print("BUILD FAILED  %s   (every arm in this file went unrun)" % p)
    for p in crashed:
        print("CRASHED       %s" % p)
    for p in failed:
        print("FAILED        %s" % p)
    by = {}
    for kind, ps in (("ok", ok), ("failed", failed), ("crashed", crashed)):
        for p in ps:
            by.setdefault(p.rsplit("/", 1)[0], {"ok": 0, "failed": 0, "crashed": 0})[kind] += 1
    for f in sorted(by):
        c = by[f]
        print("  %-28s %4d OK %3d FAILED %3d CRASHED" % (f, c["ok"], c["failed"], c["crashed"]))
    arms = len(ok) + len(failed) + len(crashed)
    print("%d files built, %d arms run: %d OK, %d FAILED, %d CRASHED, %d files did not build; thread ok=%s"
          % (len(built), arms, len(ok), len(failed), len(crashed), len(nobuild), verdict))
    if arms == 0 or verdict is None:
        print("no usable result in the transcript")
        return 2
    bad = len(failed) + len(crashed) + len(nobuild)
    if (verdict == "y") != (bad == 0):
        print("the tally and the thread's own verdict disagree: do not trust this run")
        return 2
    return 1 if bad else 0


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--pier", required=True)
    ap.add_argument("--session")
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("up"); s.add_argument("--timeout", type=int, default=600); s.set_defaults(fn=cmd_up)
    s = sub.add_parser("eval"); s.add_argument("body"); s.add_argument("--timeout", type=float, default=120)
    s.set_defaults(fn=cmd_eval)
    s = sub.add_parser("show"); s.add_argument("expr"); s.add_argument("--timeout", type=float, default=120)
    s.set_defaults(fn=cmd_show)
    s = sub.add_parser("commit"); s.add_argument("dist", nargs="?"); s.add_argument("--timeout", type=int, default=300)
    s.set_defaults(fn=cmd_commit)
    s = sub.add_parser("dojo"); s.add_argument("line"); s.add_argument("--settle", type=float, default=4)
    s.set_defaults(fn=cmd_dojo)
    s = sub.add_parser("test"); s.add_argument("paths", nargs="*"); s.add_argument("--timeout", type=int, default=900)
    s.add_argument("--verbose", action="store_true"); s.set_defaults(fn=cmd_test)
    a = ap.parse_args()
    pier = Path(a.pier).resolve()
    if FORBIDDEN_PIER_PARTS & set(pier.parts):
        raise SystemExit("refusing to touch %s" % pier)
    if not (pier / ".urb").is_dir():
        raise SystemExit("%s is not a pier" % pier)
    try:
        return a.fn(a, Ship(Idn(pier)))
    except GoofError as e:
        print("STRAND FAILED: %s" % e)
        return 1
    except ConnError as e:
        print("CONN ERROR: %s" % e)
        return 1


if __name__ == "__main__":
    sys.exit(main())
