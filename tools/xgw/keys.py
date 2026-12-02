"""Seeds, rings, passes, feeds (SPEC 4.1) and Hoon literal formatting.  Tooling only: the verifier never sees these.

ring = (can 0 ~[[8 'C'] [256 sgn-seed] [256 cry-seed] (mat dat) [(met 0 xtr) xtr]])
feed = (scot %uw (jam [[%2 ~] who rift [[life ring] ~]]))
Layouts cross-checked against the kernel (nol:nu:cric, cue) through vectors.json `identity`.
The functions here RETURN key material; callers write it to 0600 files and never print it.
"""
import hashlib
import os

from . import noun as N
from .codec import le, mat, mat_at
from .ed25519 import enc, base_mul
from .paths import write_private

M256 = (1 << 256) - 1
UW = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-~"


def luck_scalar(seed32):
    h = int.from_bytes(hashlib.sha512(le(seed32, 32)).digest(), "little")
    return (1 << 254) + (((h >> 3) & ((1 << 251) - 1)) << 3)


def seed_pub(seed32):
    return enc(base_mul(luck_scalar(seed32)))


def new_seed():
    return int.from_bytes(os.urandom(32), "little")


def make_ring(sgn_seed, cry_seed, dat, xtr=0):
    w, q = mat(dat)
    return ord("C") | (sgn_seed << 8) | (cry_seed << 264) | (q << 520) | (xtr << (520 + w))


def ring_parts(ring):
    """-> (sgn_seed, cry_seed, dat, xtr); ValueError if this is not a suite-C ring."""
    if ring & 0xff != ord("C"):
        raise ValueError("not a suite-C ring")
    dd = mat_at(ring, ring.bit_length(), 520, 104)
    if dd is None:
        raise ValueError("ring has no readable dat")
    return ((ring >> 8) & M256, (ring >> 264) & M256, dd[1], ring >> (520 + dd[0]))


def ring_to_pass(ring):
    if ring & 0xff != ord("C"):
        raise ValueError("not a suite-C ring")
    sgn = (ring >> 8) & M256
    cry = (ring >> 264) & M256
    return ord("c") | (seed_pub(sgn) << 8) | (seed_pub(cry) << 264) | ((ring >> 520) << 520)


def ring_with_xtr(ring, xtr):
    sgn, cry, dat, _ = ring_parts(ring)
    return make_ring(sgn, cry, dat, xtr)


def breach_ring(ring, new_cry_seed, xtr):
    """Same signing seed and dat (so the same name), a new messaging seed, a new tip."""
    sgn, _, dat, _ = ring_parts(ring)
    return make_ring(sgn, new_cry_seed, dat, xtr)


def uw_enc(v):
    ds = ""
    while v:
        ds = UW[v & 63] + ds
        v >>= 6
    ds = ds or "0"
    g = []
    while ds:
        g.insert(0, ds[-5:])
        ds = ds[:-5]
    return "0w" + ".".join(g)


def uw_dec(s):
    s = s.strip()
    if not s.startswith("0w"):
        raise ValueError("not a @uw")
    v = 0
    for ch in s[2:]:
        if ch == ".":
            continue
        i = UW.find(ch)
        if i < 0:
            raise ValueError("not a @uw")
        v = (v << 6) | i
    return v


def make_feed(who, rift, life, ring):
    return uw_enc(int.from_bytes(N.jam(((2, 0), (who, (rift, ((life, ring), 0))))), "little"))


def hoon_ux(n):
    h = "%x" % n
    g = []
    while len(h) > 4:
        g.insert(0, h[-4:])
        h = h[:-4]
    return "0x" + ".".join([h] + g)


def hoon_ud(n):
    s = str(int(n))
    g = []
    while len(s) > 3:
        g.insert(0, s[-3:])
        s = s[:-3]
    return ".".join([s] + g)


def write_ring(path, ring):
    write_private(path, uw_enc(ring) + "\n")


def read_ring(path):
    with open(path, "r") as fh:
        return uw_dec(fh.read())
