"""%x v1 codec: dat, pass, name, base62 data, ids, event text (Python twin of desk/lib/x-codec + the text half of x-post).

Split out of the reference twin (design ref/xref.py) that generated vectors/vectors.json; names unchanged
(CONTRACT 5.1).  Normative behaviour is SPEC.md sections 2 and 3.  Never prints key material.
"""
import hashlib
import re

from .ed25519 import p, padd, enc, dec, base_mul

DOM = ord("x"); KELVIN = 1
MAX_ID = (1 << 63) - 1
MAX_EVENTS = 32
MAX_PASS_BYTES = 88
MAX_TEXT = 2048
MAX_BODY = 65536
CANARY_ID = 20
FETCH_TIMEOUT = 30
REAL_BASE = "https://cdn.syndication.twimg.com"
UA = "groundwire-x/1"
TLD_WORDS = ("adult boutique cafe career cologne degree design direct discount domains estate "
             "exchange express frontier guitars hotels repair report review reviews tattoo today").split()


def on_curve(ugn):
    """a usable signing key: 32 bytes, canonical y (< p), decodes, not of small order (8P != identity)."""
    if ugn >> 256: return False
    if (ugn & ((1 << 255) - 1)) >= p: return False
    try: P = dec(ugn)
    except ValueError: return False
    for _ in range(3): P = padd(P, P)
    return enc(P) != 1

# ---------------- hoon hashes ----------------
def le(a, n=None):
    n = (a.bit_length() + 7)//8 if n is None else n
    return a.to_bytes(n, "little")
def shax(a): return int.from_bytes(hashlib.sha256(le(a)).digest(), "little")      # MINIMAL LE bytes
def shaf(sal, ruz):
    h = int.from_bytes(hashlib.sha256(le(sal ^ shax(ruz), max(32, (sal.bit_length()+7)//8))).digest(), "little")
    return (h & ((1 << 128) - 1)) ^ (h >> 128)
CFIG = int.from_bytes(b"cfig", "little")
# ---------------- mat / bounded rub ----------------
def mat(a):
    if a == 0: return (1, 1)
    b = a.bit_length(); c = b.bit_length()
    return (2*c + b, (1 << c) | ((b & ((1 << (c-1)) - 1)) << (c+1)) | (a << (2*c)))
def mat_at(a, m, pos, cap):
    """bounded +mat reader: (width, value) or None.  m = met 0 a; cap = max value bits."""
    c = 0
    while True:
        if c > 8: return None
        if pos + c >= m: return None
        if (a >> (pos + c)) & 1: break
        c += 1
    if c == 0: return (1, 0)
    b = (1 << (c-1)) + ((a >> (pos + c + 1)) & ((1 << (c-1)) - 1))
    if b > cap: return None
    wid = 2*c + b
    if pos + wid > m: return None
    return (wid, (a >> (pos + 2*c)) & ((1 << b) - 1))
def can0(items):
    out = 0; pos = 0
    for (w, q) in items: out |= q << pos; pos += w
    return out

# ---------------- dat / pass / fig ----------------
def make_dat(kel, pid): return can0([mat(DOM), mat(kel), mat(pid)])
def parse_dat(dat):
    m = dat.bit_length()
    if m > 104: return None
    a = mat_at(dat, m, 0, 8)
    if a is None or a[1] != DOM: return None
    b = mat_at(dat, m, a[0], 8)
    if b is None: return None
    q = a[0] + b[0]
    c = mat_at(dat, m, q, 63)
    if c is None or m != q + c[0] or c[1] == 0: return None
    if dat != make_dat(b[1], c[1]): return None
    return (b[1], c[1])
def make_pass(ugn, cry, dat, xtr):
    w, q = mat(dat)
    return ord("c") | (ugn << 8) | (cry << 264) | (q << 520) | (xtr << (520 + w))
def split_pass(pas):
    if pas & 0xff != ord("c"): return None
    m = pas.bit_length()
    if m <= 520 or m > 8*MAX_PASS_BYTES: return None
    dd = mat_at(pas, m, 520, 104)
    if dd is None: return None
    ugn = (pas >> 8) & ((1 << 256) - 1); cry = (pas >> 264) & ((1 << 256) - 1)
    xtr = pas >> (520 + dd[0])
    if pas != make_pass(ugn, cry, dd[1], xtr): return None
    return (ugn, cry, dd[1], xtr)
def fig(ugn, dat):
    if not on_curve(ugn): return None
    mit = shax(ugn | (dat << 256)) & ((1 << 255) - 1)      # scap clears bit 255
    tgn = enc(padd(dec(ugn), base_mul(mit)))
    return shaf(CFIG, tgn)
def star_ok(who): return (who >> 64) != 0 and (who >> 128) == 0 and 256 <= (who & 0xffff)

# ---------------- base62 / data ----------------
B62 = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
def b62_encode(v, length):
    s = ""
    for _ in range(length): s = B62[v % 62] + s; v //= 62
    if v: raise ValueError("value does not fit")
    return s
def b62_decode(s):
    if not (1 <= len(s) <= 96): return None
    v = 0
    for ch in s:
        i = B62.find(ch)
        if i < 0: return None
        v = v*62 + i
    return v
def fief_ok(ip, port, test=False):
    if not (1 <= port <= 65535): return False
    top = ip >> 24
    if top == 0 or top >= 224: return False
    if top == 127 and not test: return False
    return True
def en_data(ugn, cry, fief=None):
    a = (1 if fief else 0) | (ugn << 8) | (cry << 264)
    if fief: a |= (fief[0] << 520) | (fief[1] << 552)
    return b62_encode(a, 96 if fief else 88)
def de_data(s):
    n = len(s)
    if n not in (88, 96): return None
    v = b62_decode(s)
    if v is None: return None
    nb = 65 if n == 88 else 71
    if v >> (8*nb): return None
    if (v & 0xff) != (0 if n == 88 else 1): return None
    ugn = (v >> 8) & ((1 << 256) - 1); cry = (v >> 264) & ((1 << 256) - 1)
    fief = None if n == 88 else ((v >> 520) & 0xffffffff, (v >> 552) & 0xffff)
    return (ugn, cry, fief)

# ---------------- ids / text ----------------
def parse_id(t):
    if not isinstance(t, str) or not (1 <= len(t) <= 19): return None
    if t[0] == "0" or any(c not in "0123456789" for c in t): return None
    v = int(t)
    return v if 1 <= v <= MAX_ID else None
_MENTION = re.compile(r"@[A-Za-z0-9_]{1,15}\Z")
def tokens(text):
    b = text.encode("utf-8")
    if len(b) > MAX_TEXT: return None
    out = []; cur = bytearray()
    for c in b:
        if c in (0x20, 0x0a, 0x0d, 0x09):
            if cur: out.append(cur.decode("ascii")); cur = bytearray()
        elif 0x21 <= c <= 0x7e: cur.append(c)
        else: return None
    if cur: out.append(cur.decode("ascii"))
    while out and _MENTION.match(out[0]): out.pop(0)
    return out
_NYM = re.compile(r"\.[a-z.]{1,159}\Z")
OPS = {"%spawn": "spawn", "%rekey": "rekey", "%breach": "breach"}
def parse_event(text):
    tok = tokens(text)
    if tok is None or len(tok) != 3: return None
    if tok[0] not in OPS or not _NYM.match(tok[1]): return None
    dd = de_data(tok[2])
    if dd is None: return None
    return dict(op=OPS[tok[0]], nym=tok[1], ugn=dd[0], cry=dd[1], fief=dd[2])
def has_groundwire(text):
    """SPEC 3.1: the root text IS the one word `groundwire` (surrounding SP/LF/CR/TAB stripped, A-Z lowercased)."""
    b = text.encode("utf-8")
    if len(b) > MAX_TEXT: return False
    return bytes((c + 32 if 0x41 <= c <= 0x5a else c) for c in b.strip(b" \n\r\t")) == b"groundwire"
def event_text(op, nym, data):
    """What tooling emits: one blank line between the three lines, no trailing newline (SPEC 3.3)."""
    return "%" + op + "\n\n" + nym + "\n\n" + data

