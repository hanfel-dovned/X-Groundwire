"""The chain walk and the fork rule (Python twin of desk/lib/x-verify; SPEC 6.1 A4, 6.2, 7.1).

Split out of the reference twin that generated vectors/vectors.json.  The check ORDER is part of the contract:
the vectors compare flaw tags.  `walk` keeps no state: it re-checks every post in hand on each call.
"""
from .codec import (KELVIN, MAX_ID, MAX_EVENTS, split_pass, parse_dat, star_ok, fig, make_dat, make_pass,
                    fief_ok, has_groundwire, parse_event)
from . import mnemonym


def check_claim(claim, nym_of):
    """every check on (who, pass) that needs no network.
    -> ("flaw", tag) | ("ok", (ugn, cry, dat, root_id, tip_id, nym))"""
    who, pas = claim
    sp = split_pass(pas)
    if sp is None: return ("flaw", "pass")
    ugn, cry, dat, xtr = sp
    dt = parse_dat(dat)
    if dt is None: return ("flaw", "dat")
    if dt[0] != KELVIN: return ("flaw", "kelvin")
    if not star_ok(who) or fig(ugn, dat) != who: return ("flaw", "name")
    if not (dt[1] < xtr <= MAX_ID): return ("flaw", "xtr")
    nym = nym_of(who)
    if nym is None: return ("flaw", "nym")
    return ("ok", (ugn, cry, dat, dt[1], xtr, nym))
def walk(claim, pos, nym_of, test=False):
    """claim: None or (who, pas).  pos: posts fetched so far, TIP FIRST.
    -> ("flaw", tag) | ("need", id) | ("ok", proof)"""
    if not pos or len(pos) > MAX_EVENTS + 1: return ("flaw", "count")
    if claim is not None:
        who, pas = claim
        ck = check_claim(claim, nym_of)
        if ck[0] == "flaw": return ck
        c_ugn, c_cry, c_dat, c_root, c_xtr, c_nym = ck[1]
        if pos[0]["id"] != c_xtr: return ("flaw", "event-id")
    evs = []
    k = len(pos) - 1
    for i, q in enumerate(pos):
        if q["author"] != pos[0]["author"]: return ("flaw", "author")
        if q["edited"]: return ("flaw", "edited")
        if i > 0:
            if pos[i-1]["parent"] != q["id"]: return ("flaw", "link")
        if q["parent"] is None:                       # the root
            if i != k: return ("flaw", "link")
            if i == 0: return ("flaw", "no-event")
            if not has_groundwire(q["text"]): return ("flaw", "root-text")
            if claim is not None and q["id"] != c_root: return ("flaw", "root-id")
            break
        if i + 1 > MAX_EVENTS: return ("flaw", "count")
        ev = parse_event(q["text"])
        if ev is None: return ("flaw", "text")
        if ev["nym"] != (c_nym if claim is not None else (evs[0]["nym"] if evs else ev["nym"])):
            return ("flaw", "nym")
        if ev["ugn"] != (c_ugn if claim is not None else (evs[0]["ugn"] if evs else ev["ugn"])):
            return ("flaw", "ugn")
        if i == 0:
            if claim is not None and ev["cry"] != c_cry: return ("flaw", "cry")
            if ev["fief"] is not None and not fief_ok(ev["fief"][0], ev["fief"][1], test):
                return ("flaw", "fief")
        if not (q["parent"] < q["id"]): return ("flaw", "order")
        if claim is not None and q["parent"] < c_root: return ("flaw", "root-id")
        evs.append(ev)
        if i == k: return ("need", q["parent"])
    root = pos[k]; n = k
    for j in range(n):                                # evs is tip-first; evs[n-1] is event 1
        is_first = (j == n - 1)
        if (evs[j]["op"] == "spawn") != is_first: return ("flaw", "op")
    tip = pos[0]; tev = evs[0]
    if claim is None:
        dat = make_dat(KELVIN, root["id"])
        who = fig(tev["ugn"], dat)
        if who is None or not star_ok(who): return ("flaw", "name")
        if nym_of(who) != tev["nym"]: return ("flaw", "nym")
        pas = make_pass(tev["ugn"], tev["cry"], dat, tip["id"])
    rift = sum(1 for e in evs if e["op"] == "breach")
    return ("ok", dict(who=who, pas=pas, nym=(c_nym if claim is not None else tev["nym"]), life=n, rift=rift, fief=tev["fief"],
                       sponsor=(who if tev["fief"] is not None else None),
                       author=root["author"], handle=root["handle"], name=root["name"],
                       root=root["id"], tip=tip["id"], chain=[q["id"] for q in reversed(pos[:k])],
                       replies=tip["replies"], until=max(q["until"] for q in pos), created=root["created"]))

# ---------------- the fork rule (SPEC 7.1) ----------------
def relate(pin, new):
    """How a shown event chain stands to the pinned one.  Both are the event ids of two valid chains of ONE
    comet (same root, same author), event 1 first.  Where they first differ the two posts are replies to the same
    parent, and the EARLIER reply (the lower id) is the canonical one.
    -> "same" | "ahead" (the pin is a proper prefix: newer events) | "behind" (a stale claim)
       | "win" (fork: the shown branch is the earlier reply) | "lose" (fork: it is the later reply)"""
    for a, b in zip(pin, new):
        if a != b:
            return "win" if b < a else "lose"
    if len(pin) == len(new): return "same"
    return "ahead" if len(pin) < len(new) else "behind"

# ---------------- the walk as the tooling runs it ----------------
class ChainError(Exception):
    def __init__(self, tag): Exception.__init__(self, tag); self.tag = tag
def verify_chain(fetch, claim=None, tip=None, test=False, nym_of=None):
    """fetch(id) -> (kind, value) as read_response.  Walks tip -> root; raises ChainError(tag).
    The proof's reply count is information only: no rule reads it (anyone on X can reply to any post)."""
    if nym_of is None: nym_of = mnemonym.nym_of
    pid = split_pass(claim[1])[3] if claim is not None and split_pass(claim[1]) else tip
    if pid is None: raise ChainError("bad-id")
    pos = []
    while True:
        kind, val = fetch(pid)
        if kind != "post": raise ChainError(val if kind == "junk" else kind)
        pos.append(val)
        r = walk(claim, pos, nym_of, test)
        if r[0] == "flaw": raise ChainError(r[1])
        if r[0] == "ok": break
        pid = r[1]
    return dict(r[1])
