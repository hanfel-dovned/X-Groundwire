"""Nouns for a vere conn.sock: jam/cue, newt framing, and the few shapes the tooling builds.

atom -> int (>= 0); cell -> 2-tuple (head, tail), right-nested.

Provenance: a compact re-implementation of groundwire `causeway/desktop/gw/noun.py` (same representation and
the same atom-backref rule as vere's u3s_jam: an atom is re-encoded inline unless it is strictly wider than
its backref position; cells always backref).  jam and cue are iterative; cue is bounds-checked.
"""


def mat(a):
    """(bit_count, value) of the length-prefixed coding of atom a, LSB first."""
    if a == 0:
        return (1, 1)
    b = a.bit_length()
    c = b.bit_length()
    return (2 * c + b, (1 << c) | ((b & ((1 << (c - 1)) - 1)) << (c + 1)) | (a << (2 * c)))


def rub(val, pos, limit):
    """Decode a mat at bit pos of val (limit = number of valid bits) -> (atom, new_pos)."""
    c = 0
    while not (val >> (pos + c)) & 1:
        c += 1
        if pos + c > limit:
            raise ValueError("rub: truncated")
    pos += c + 1
    if c == 0:
        return 0, pos
    b = (1 << (c - 1)) | ((val >> pos) & ((1 << (c - 1)) - 1))
    pos += c - 1
    if pos + b > limit:
        raise ValueError("rub: truncated atom")
    return (val >> pos) & ((1 << b) - 1), pos + b


def jam(noun):
    """Serialize a noun; returns little-endian bytes."""
    out = 0
    pos = 0
    refs = {}
    stack = [noun]
    while stack:
        n = stack.pop()
        if isinstance(n, tuple):
            if len(n) != 2:
                raise ValueError("cells are 2-tuples")
            bak = refs.get(n)
            if bak is not None:
                w, q = mat(bak)
                out |= (3 | (q << 2)) << pos
                pos += 2 + w
            else:
                refs[n] = pos
                out |= 1 << pos
                pos += 2
                stack.append(n[1])
                stack.append(n[0])
        elif isinstance(n, int) and not isinstance(n, bool) and n >= 0:
            bak = refs.get(n)
            if bak is not None and n.bit_length() > bak.bit_length():
                w, q = mat(bak)
                out |= (3 | (q << 2)) << pos
                pos += 2 + w
            else:
                if bak is None:
                    refs[n] = pos
                w, q = mat(n)
                out |= (q << 1) << pos
                pos += 1 + w
        else:
            raise TypeError("not a noun: %s" % type(n).__name__)
    return out.to_bytes((pos + 7) // 8, "little")


def cue(data):
    """Deserialize a jam given as bytes or as an int atom."""
    if isinstance(data, (bytes, bytearray)):
        val = int.from_bytes(data, "little")
        limit = len(data) * 8
    else:
        val = int(data)
        limit = val.bit_length()
    if limit == 0:
        raise ValueError("cue: empty")
    refs = {}
    stack = []
    pos = 0
    while True:
        start = pos
        if pos >= limit:
            raise ValueError("cue: truncated")
        if not (val >> pos) & 1:
            noun, pos = rub(val, pos + 1, limit)
            refs[start] = noun
        elif not (val >> (pos + 1)) & 1:
            pos += 2
            stack.append([start, None])
            continue
        else:
            bak, pos = rub(val, pos + 2, limit)
            if bak not in refs:
                raise ValueError("cue: dangling backref")
            noun = refs[bak]
        while True:
            if not stack:
                return noun
            frame = stack[-1]
            if frame[1] is None:
                frame[1] = noun
                break
            stack.pop()
            noun = (frame[1], noun)
            refs[frame[0]] = noun


def newt_encode(noun):
    """jam + the 5-byte newt header (tag 0x00, u32 LE length)."""
    b = jam(noun)
    return b"\x00" + len(b).to_bytes(4, "little") + b


def tas(s):
    return int.from_bytes(s.encode("utf-8"), "little") if s else 0


cord = tas


def from_cord(a):
    if not isinstance(a, int):
        raise ValueError("not an atom")
    return a.to_bytes((a.bit_length() + 7) // 8, "little").decode("utf-8", "replace")


def nlist(items):
    out = 0
    for x in reversed(list(items)):
        out = (x, out)
    return out


def path(*knots):
    return nlist(k if isinstance(k, int) else tas(k) for k in knots)


def list_iter(noun):
    while noun != 0:
        if not isinstance(noun, tuple):
            raise ValueError("improper list")
        yield noun[0]
        noun = noun[1]


def from_tape(noun):
    return bytes(list_iter(noun)).decode("utf-8", "replace")


def text_of(noun):
    """A cord or a tape -> str (strands may hand back either)."""
    return from_cord(noun) if isinstance(noun, int) else from_tape(noun)
