"""Mining a comet name under a star (SPEC 2.3, CONTRACT 5.1) and the kernel's opinion of a name.

Two miners behind the same post-checks (cli `begin`): the pure-Python one (default: no 8 GB loom, no Hoon
expression built from input) and the release's `comet_miner`.  `kernel_name` asks the runtime's own Hoon for
the name of a PUBLIC pass, so a disagreement between this code and the kernel is caught before anything is
posted.  Rings never leave this process except into a 0600 file written by the caller.
"""
import hashlib
import os
import re
import subprocess
import sys
import time

from . import keys, mnemonym, obphon
from .codec import CFIG, MAX_ID, le, shaf, star_ok
from .ed25519 import base_mul, enc, padd
from .paths import XgwError

STAR = 0x42cd                         # ~daplyd, the star every Groundwire tool mines under
_M128 = (1 << 128) - 1
_SECRET_LINE = re.compile(r"^\s*(seed|ring|feed)\s*:", re.I)
_ANSI = re.compile(r"\x1b\[[0-9;]*m")


def _try_seed(sgn_seed, dat_bytes, star):
    """The name for one signing seed, or None if it is not under `star` (None = any star)."""
    A = base_mul(keys.luck_scalar(sgn_seed))
    ugn = enc(A)
    mit = int.from_bytes(hashlib.sha256(le(ugn, 32) + dat_bytes).digest(), "little") & ((1 << 255) - 1)
    who = shaf(CFIG, enc(padd(A, base_mul(mit))))
    if star is not None and (who & 0xffff) != star:
        return None
    return who


def _work(args):
    """One worker slice: try seeds until a hit or the deadline.  -> (sgn_seed | None, who, tries)."""
    dat, star, deadline, limit = args
    dat_bytes = le(dat)
    tries = 0
    while tries < limit and time.time() < deadline:
        seed = int.from_bytes(os.urandom(32), "little")
        tries += 1
        who = _try_seed(seed, dat_bytes, star)
        if who is None or not star_ok(who):
            continue
        nym = mnemonym.nym_of(who)
        if nym is None or mnemonym.has_tld_word(nym):
            continue
        return (seed, who, tries)
    return (None, 0, tries)


def mine_python(dat, star=STAR, budget_s=60.0, workers=1):
    """Mine in pure Python -> (ring, who, tries), or None when the budget ran out (run again: memoryless).

    A name is accepted only if it is `star_ok`, its low 16 bits equal `star`, and its mnemonym holds no
    TLD word.  star=None accepts any star (tests).  The ring has no xtr yet.  workers > 1 runs that many
    child interpreters (`python -m xgw.miner`); a hit comes back over a private pipe, never argv or env.
    """
    deadline = time.time() + budget_s
    hit = None
    tries = 0
    if workers and workers > 1:
        hit, tries = _mine_children(dat, star, deadline, workers)
    while hit is None and time.time() < deadline:
        seed, who, n = _work((dat, star, deadline, 1 << 62))
        tries += n
        if seed is not None:
            hit = (seed, who)
    if hit is None:
        return None
    return (keys.make_ring(hit[0], keys.new_seed(), dat, 0), hit[1], tries)


def _mine_children(dat, star, deadline, workers):
    env = dict(os.environ)
    env["PYTHONPATH"] = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    argv = [sys.executable, "-m", "xgw.miner", "%x" % dat, "any" if star is None else "%x" % star,
            repr(deadline)]
    procs = []
    hit = None
    tries = 0
    try:
        for _ in range(workers):
            procs.append(subprocess.Popen(argv, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                                          stderr=subprocess.DEVNULL, env=env))
        live = list(procs)
        while live and hit is None and time.time() < deadline + 5:
            for pr in list(live):
                if pr.poll() is None:
                    continue
                live.remove(pr)
                f = pr.stdout.read().decode("ascii", "replace").split()
                if len(f) == 3:
                    tries += int(f[2])
                    if f[0] != "-" and hit is None:
                        hit = (int(f[0], 16), int(f[1], 16))
            if hit is None:
                time.sleep(0.1)
    except (OSError, ValueError):
        pass
    finally:
        for pr in procs:
            if pr.poll() is None:
                pr.kill()
            try:
                pr.wait(5)
                pr.stdout.close()
            except Exception:
                pass
    return hit, tries


def _child_main(argv):
    """`python -m xgw.miner <dat hex> <star hex|any> <deadline>`: one worker; its stdout is the parent's pipe."""
    dat = int(argv[0], 16)
    star = None if argv[1] == "any" else int(argv[1], 16)
    seed, who, n = _work((dat, star, float(argv[2]), 1 << 62))
    sys.stdout.write("%s %x %d\n" % ("-" if seed is None else "%x" % seed, who, n))
    return 0


def tweak_expr(post_id):
    """The Hoon expression comet_miner evaluates for `dat`.  Built ONLY from a validated int."""
    if not isinstance(post_id, int) or isinstance(post_id, bool) or not (1 <= post_id <= MAX_ID):
        raise ValueError("post id out of range")
    return "(can 0 (mat %%x) (mat 1) (mat %s) ~)" % keys.hoon_ud(post_id)


def scrub(text):
    """Drop every line that could carry key material, and any long @uw / @ux token, from tool output."""
    out = []
    for line in _ANSI.sub("", text).splitlines():
        if _SECRET_LINE.match(line):
            continue
        out.append(re.sub(r"0[wx][0-9A-Za-z.~-]{24,}", "<redacted>", line))
    return "\n".join(out)


def mine_binary(path, post_id, star=STAR, timeout=900):
    """Run the release's comet_miner -> (ring, who, tries).  stdout is piped and parsed here; the `seed:`,
    `ring:` and `feed:` lines are never echoed, logged or put into an error."""
    name = obphon.num_to_patp(star).lstrip("~")
    try:
        r = subprocess.run([str(path), "-c", "--tweak", tweak_expr(post_id), name], stdin=subprocess.DEVNULL,
                           stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=timeout)
    except subprocess.TimeoutExpired:
        raise XgwError("comet_miner did not finish in %d s" % timeout, 4,
                       next_step="run the same command again, or use --miner python") from None
    except OSError as e:
        raise XgwError("comet_miner could not run (%s)" % e.__class__.__name__, 1,
                       next_step="xgw begin --miner python") from None
    out = r.stdout.decode("utf-8", "replace")
    ring = who = None
    tries = 0
    for line in out.splitlines():
        k, _, v = line.partition(":")
        k, v = k.strip(), v.strip()
        try:
            if k == "ring":
                ring = keys.uw_dec(v)
            elif k == "comet":
                who = obphon.patp_to_num(v)
            elif k == "tries":
                tries = int(v.replace(".", "").replace(",", ""))
        except ValueError:
            pass
    if r.returncode != 0 or ring is None or who is None:
        tail = scrub(out + "\n" + r.stderr.decode("utf-8", "replace")).splitlines()[-6:]
        raise XgwError("comet_miner failed (exit %d): %s" % (r.returncode, " | ".join(t for t in tail if t.strip())),
                       1, next_step="xgw begin --miner python")
    return (ring, who, tries)


def kernel_name(vere, pas, timeout=120):
    """The kernel's name for a PUBLIC pass: `fig:ex:(com:nu:cric:crypto <pass>)` under `<vere> eval`."""
    expr = "`@`fig:ex:(com:nu:cric:crypto %s)\n" % keys.hoon_ux(pas)
    try:
        r = subprocess.run([str(vere), "eval"], input=expr.encode(), stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, timeout=timeout)
    except (OSError, subprocess.TimeoutExpired) as e:
        raise XgwError("the runtime could not evaluate the name check (%s)" % e.__class__.__name__, 1,
                       next_step="xgw doctor") from None
    out = _ANSI.sub("", r.stdout.decode("utf-8", "replace"))
    for line in reversed(out.splitlines()):
        line = line.strip()
        if re.match(r"[0-9]{1,3}(\.[0-9]{3})*\Z", line):
            return int(line.replace(".", ""))
    raise XgwError("the runtime gave no name for the pass (the kernel rejects it)", 1)


if __name__ == "__main__":
    sys.exit(_child_main(sys.argv[1:]))
