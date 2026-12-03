#!/usr/bin/env python3
"""Generate vectors/vectors.json and vectors/fixtures/*.json from the Python twin (tools/xgw).  Deterministic.

  python3 tools/gen_vectors.py            regenerate in memory and COMPARE with the files (exit 1 on a difference)
  python3 tools/gen_vectors.py --write    overwrite the files (then: make fix, and run both test suites)

Generalised from the design reference generator: same scenarios, same order, same output bytes (the "about"
string inside vectors.json still names the design files it first came from).  All key material in the
vectors is TEST-ONLY (seeds are sha256 of public labels).
"""
import hashlib, json, os, sys
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO, "tools"))
from xgw import codec, ed25519, keys, mnemonym, noun as N, obphon, verify, xapi


class _Twin:
    """The reference twin's single namespace, over the split modules."""
    def __getattr__(self, name):
        for mod in (codec, verify, xapi, keys, ed25519):
            if hasattr(mod, name):
                return getattr(mod, name)
        raise AttributeError(name)


X = _Twin()
nym_of = mnemonym.nym_of
def hx(n): return "0x%x" % n
def patp(n): return obphon.num_to_patp(n)
uw_enc = keys.uw_enc
def feed(who, rift, life, ring): return keys.make_feed(who, rift, life, ring)
def seed(tag): return int.from_bytes(hashlib.sha256(tag.encode()).digest(), "little")

R, E1, E2, E3, EF, R2 = (2000000000000000000, 2000000000000000111, 2000000000000000222,
                         2000000000000000333, 2000000000000000444, 1999999999999999555)
E0 = 2000000000000000055                        # an EARLIER reply to the root than E1: the other branch of a fork
AUTH, AUTH2 = 42, 43
dat = X.make_dat(1, R)
# deterministic "mining": first n whose name has a star numeric sponsor and a TLD-free nym
n = 0
while True:
    sgn = seed("xgw-vector-sgn-%d" % n)
    ugn = X.seed_pub(sgn); who = X.fig(ugn, dat)
    nym = nym_of(who)
    if X.star_ok(who) and not any(w in X.TLD_WORDS for w in nym.split(".")): break
    n += 1
crys = [seed("xgw-vector-cry-%d" % i) for i in (1, 2, 3, 4)]
cryp = [X.seed_pub(c) for c in crys]
FIEF = ((203 << 24) | (0 << 16) | (113 << 8) | 7, 31337)
d1 = X.en_data(ugn, cryp[0]); d1f = X.en_data(ugn, cryp[0], FIEF)
d2 = X.en_data(ugn, cryp[1], FIEF); d3 = X.en_data(ugn, cryp[2], FIEF)
ring1 = X.make_ring(sgn, crys[0], dat, E1); pas1 = X.ring_to_pass(ring1)
ring3 = X.make_ring(sgn, crys[2], dat, E3); pas3 = X.ring_to_pass(ring3)
d0 = X.en_data(ugn, cryp[3])                    # the fork branch: same signing key, another messaging key
ring0 = X.make_ring(sgn, crys[3], dat, E0); pas0 = X.ring_to_pass(ring0)
assert pas0 == X.make_pass(ugn, cryp[3], dat, E0) and X.fig(ugn, dat) == who
assert pas1 == X.make_pass(ugn, cryp[0], dat, E1) and pas3 == X.make_pass(ugn, cryp[2], dat, E3)
assert X.split_pass(pas1) == (ugn, cryp[0], dat, E1)

def body(pid, author, text, parent=None, cc=0, edited=False, stale=False, handle="alice", name="Alice", ms=1796036723000):
    b = {"__typename": "Tweet", "lang": "en", "favorite_count": 0, "created_at": "2026-11-30T10:05:23.000Z",
         "display_text_range": [0, len(text)], "entities": {}, "id_str": str(pid), "text": text,
         "user": {"id_str": str(author), "name": name, "screen_name": handle, "is_blue_verified": False,
                  "profile_image_shape": "Circle", "verified": False},
         "edit_control": {"edit_tweet_ids": [str(pid)] if not edited else [str(pid), str(pid + 1)],
                          "editable_until_msecs": str(ms), "edits_remaining": "5" if not edited else "4",
                          "is_edit_eligible": True},
         "conversation_count": cc, "news_action_type": "conversation", "isEdited": edited, "isStaleEdit": stale}
    if parent is not None:
        b["in_reply_to_status_id_str"] = str(parent); b["in_reply_to_user_id_str"] = str(author)
        b["in_reply_to_screen_name"] = handle
    return b
T_SPAWN = X.event_text("spawn", nym, d1)
T_REKEY = X.event_text("rekey", nym, d2)
T_BREACH = X.event_text("breach", nym, d3)
T_SPAWN_EARLY = X.event_text("spawn", nym, d0)
T_SPAWN_1NL = "%spawn\n" + nym + "\n" + d1          # the single-newline layout: still valid (SPEC 3.3)
assert T_SPAWN == "%spawn\n\n" + nym + "\n\n" + d1 and X.parse_event(T_SPAWN) == X.parse_event(T_SPAWN_1NL) != None
TOMB = {"__typename": "TweetTombstone", "tombstone": {"text": {"entities": [], "rtl": False,
        "text": "This post was deleted by the post author. Learn more"}}}
FX = {
  "root":          body(R, AUTH, "groundwire", cc=1),
  "spawn":         body(E1, AUTH, T_SPAWN, parent=R, cc=0),
  "spawn-replied": body(E1, AUTH, T_SPAWN, parent=R, cc=1),
  "spawn-early":   body(E0, AUTH, T_SPAWN_EARLY, parent=R, cc=0),
  "rekey":         body(E2, AUTH, T_REKEY, parent=E1, cc=1),
  "breach":        body(E3, AUTH, T_BREACH, parent=E2, cc=0),
  "tombstone":     TOMB,
  "foreign":       body(EF, AUTH2, T_SPAWN, parent=R, cc=0, handle="mallory", name="Mallory"),
  "edited":        body(E1, AUTH, T_SPAWN, parent=R, cc=0, edited=True, stale=True),
  "canary":        body(20, 12, "just setting up my twttr", cc=19264, handle="jack", name="jack", ms=1142976014000),
}
def P(name, **over):
    k, q = X.post_of(FX[name], int(FX[name].get("id_str", "0") or 0))
    assert k == "post", (name, k, q)
    q = dict(q); q.update(over); return q
def show(res):
    k, v = res
    if k != "ok": return {"result": k, "value": v if k == "flaw" else str(v)}
    return {"result": "ok", "who": patp(v["who"]), "who_hex": hx(v["who"]), "pass": hx(v["pas"]), "nym": v["nym"], "life": v["life"],
            "rift": v["rift"], "fief": (None if v["fief"] is None else {"ip": v["fief"][0], "port": v["fief"][1]}),
            "sponsor": (None if v["sponsor"] is None else patp(v["sponsor"])), "author": str(v["author"]),
            "handle": v["handle"], "name": v["name"], "root": str(v["root"]), "tip": str(v["tip"]),
            "chain": [str(c) for c in v["chain"]], "replies": v["replies"], "until": v["until"], "created": v["created"]}
def jp(q):
    q = dict(q); 
    for f in ("id", "author"): q[f] = str(q[f])
    q["parent"] = None if q["parent"] is None else str(q["parent"]); return q
SC = []
def scen(name, claim, posts, test=False, note=""):
    res = X.walk(claim, posts, nym_of, test)
    SC.append({"name": name, "note": note, "test_mode": test,
               "claim": None if claim is None else {"who": patp(claim[0]), "who_hex": hx(claim[0]), "pass": hx(claim[1])},
               "posts_tip_first": [jp(q) for q in posts], "expect": show(res)})
    return res
c1 = (who, pas1); c3 = (who, pas3)
root, spawn, spawnr, rekey, breach = P("root"), P("spawn"), P("spawn-replied"), P("rekey"), P("breach")
scen("life1-step1-need-root", c1, [spawn])
r1 = scen("life1-claim-ok", c1, [spawn, root]); assert r1[0] == "ok" and r1[1]["pas"] == pas1
r1m = scen("life1-manual-ok", None, [spawn, root]); assert r1m[1]["who"] == who and r1m[1]["pas"] == pas1
r3 = scen("life3-claim-ok", c3, [breach, rekey, spawnr, root]); assert r3[1]["life"] == 3 and r3[1]["rift"] == 1
r3m = scen("life3-manual-ok", None, [breach, rekey, spawnr, root]); assert r3m[1]["pas"] == pas3
r = scen("tip-with-replies-ok", c1, [spawnr, root], note="replies are information: anyone can reply on X, so neither the walk nor the policy reads the count")
assert r[0] == "ok" and r[1]["replies"] == 1 and dict(r[1], replies=0) == r1[1]
c0 = (who, pas0); early = P("spawn-early")
r0 = scen("fork-early-claim-ok", c0, [early, root], note="a second %spawn reply to the same root with the same signing key: a valid chain of the SAME comet. Which one a verifier follows is the fork rule (SPEC 7.1), not the walk")
assert r0[0] == "ok" and r0[1]["who"] == who and r0[1]["pas"] == pas0 and r0[1]["chain"] == [E0]
r0m = scen("fork-early-manual-ok", None, [early, root]); assert r0m[1] == r0[1]
scen("fork-early-claim-against-late-tip", c0, [spawn, root], note="the claim names the early branch; the late branch's post is not its tip")
scen("foreign-author", None, [P("foreign"), root])
scen("edited-spawn", c1, [P("edited"), root])
scen("wrong-nym", c1, [P("spawn", text=X.event_text("spawn", ".abducts", d1)), root])
scen("rekey-first", c1, [P("spawn", text=X.event_text("rekey", nym, d1)), root])
scen("spawn-twice", c3, [P("breach", text=X.event_text("spawn", nym, d3)), rekey, spawnr, root])
scen("root-no-groundwire", c1, [spawn, P("root", text="gm")])
scen("root-is-a-reply-needs-more", c1, [spawn, P("root", parent=1999999999999999999)])
scen("extra-token", c1, [P("spawn", text=T_SPAWN + " x"), root])
scen("tco-in-place-of-nym", c1, [P("spawn", text=X.event_text("spawn", "https://t.co/AbCdEfGhIj", d1)), root])
scen("non-ascii", c1, [P("spawn", text="%spawn " + nym + " " + d1), root])
scen("mention-prefix-ok", c1, [P("spawn", text="@bob @carol_1 " + T_SPAWN), root])
scen("space-separated-ok", c1, [P("spawn", text="%spawn " + nym + "  \n\n" + d1 + "\n"), root])
scen("cry-mismatch", (who, X.make_pass(ugn, cryp[1], dat, E1)), [spawn, root])
scen("foreign-kelvin", (who, X.make_pass(ugn, cryp[0], X.make_dat(2, R), E1)), [spawn, root])
scen("claim-tip-not-fetched-first", c3, [spawn, root])
scen("claim-wrong-root", (X.fig(ugn, X.make_dat(1, R2)), X.make_pass(ugn, cryp[0], X.make_dat(1, R2), E1)), [spawn, root],
     note="a name minted for another root R2, pointed at R's thread: the nym in the thread is not this name's")
scen("tip-is-root", None, [root])
scen("fief-loopback-refused", None, [P("spawn", text=X.event_text("spawn", nym, X.en_data(ugn, cryp[0], ((127 << 24) | 1, 31001)))), root])
scen("fief-loopback-test-mode-ok", None, [P("spawn", text=X.event_text("spawn", nym, X.en_data(ugn, cryp[0], ((127 << 24) | 1, 31001)))), root], test=True)
scen("fief-ok", None, [P("spawn", text=X.event_text("spawn", nym, d1f)), root])
scen("ugn-changed-midchain", c3, [breach, P("rekey", text=X.event_text("rekey", nym, X.en_data(X.seed_pub(seed("other")), cryp[1]))), spawnr, root])
scen("link-broken", c3, [breach, spawnr, root])
# --- added after verification: every flaw tag, the order of checks, the proof's field sources
def mk(pid, text, parent, author=AUTH, handle="alice", name="Alice", edited=False, replies=0, until=1796036723000, created="c"):
    return dict(id=pid, author=author, handle=handle, name=name, text=text, parent=parent, edited=edited, replies=replies, until=until, created=created)
ev = lambda op, data=None, n=None: X.event_text(op, n or nym, data or d1)
sp = lambda **k: mk(E1, T_SPAWN, R, **k)
rt = lambda **k: mk(R, "groundwire", None, **dict(dict(replies=1), **k))
def chain(n):                                   # n events with ids R+n .. R+1, then the root
    return [mk(R + i, ("%spawn" if i == 1 else "%rekey") + " " + nym + " " + d1, R + i - 1) for i in range(n, 0, -1)] + [rt()]
cN = lambda n: (who, X.make_pass(ugn, cryp[0], dat, R + n))
r = scen("proof-handle-name-from-root", None, [sp(handle="tiph", name="TipN"), rt(handle="rooth", name="RootN")],
         note="handle and name in the proof are the ROOT post's"); assert r[1]["handle"] == "rooth" and r[1]["name"] == "RootN"
r = scen("proof-until-max-is-root", None, [sp(until=5), rt(until=9)], note="until is the maximum over every post, the root included"); assert r[1]["until"] == 9
r = scen("proof-until-max-is-tip", None, [sp(until=9), rt(until=5)]); assert r[1]["until"] == 9
r = scen("proof-replies-from-tip", c1, [sp(replies=0), rt(replies=7)], note="replies is the TIP's count"); assert r[1]["replies"] == 0
r = scen("proof-created-from-root", None, [sp(created="tipc"), rt(created="rootc")], note="created in the proof is the ROOT post's"); assert r[1]["created"] == "rootc"
rz = scen("proof-replies-zero", c1, [sp(replies=0), rt()])
r = scen("proof-replies-change-nothing-else", c1, [sp(replies=4242), rt()], note="a tip with any number of replies gives the same proof, the count aside")
assert r[0] == "ok" and r[1]["replies"] == 4242 and dict(r[1], replies=0) == rz[1]
scen("no-posts-claim", c1, [], note="W0 comes before every claim check")
scen("no-posts", None, [])
scen("count-before-claim-flaw", (who, 5), [], note="W0 (count) precedes check-claim (pass)")
scen("34-posts", None, chain(33) + [rt()])
scen("32-events-ok", cN(32), chain(32))
scen("32-events-need-root", cN(32), chain(32)[:-1])
scen("33-events", cN(33), chain(33))
scen("33-events-no-root-yet", cN(33), chain(33)[:-1])
scen("claim-bad-pass", (who, 5), [sp(), rt()])
scen("claim-bad-dat", (who, X.make_pass(ugn, cryp[0], 77, 5)), [sp(), rt()])
scen("claim-name-wrong", (who ^ (1 << 100), pas1), [sp(), rt()])
scen("claim-name-galaxy-sponsor", ((who >> 16 << 16) | 5, pas1), [sp(), rt()])
scen("claim-xtr-equals-root", (who, X.make_pass(ugn, cryp[0], dat, R)), [sp(), rt()])
scen("claim-xtr-zero", (who, X.make_pass(ugn, cryp[0], dat, 0)), [sp(), rt()])
scen("claim-xtr-2^63", (who, X.make_pass(ugn, cryp[0], dat, 1 << 63)), [sp(), rt()])
scen("claim-flaw-before-event-id", (who, X.make_pass(ugn, cryp[0], dat, R)), [rekey, root], note="check-claim flaws precede W1")
scen("order-parent-above", None, [mk(E1, T_SPAWN, R + 200)])
scen("order-parent-equal", None, [mk(E1, T_SPAWN, E1)])
scen("claim-parent-below-root", c1, [mk(E1, T_SPAWN, R - 1)])
scen("claim-root-id", c1, [mk(E1, T_SPAWN, R + 5), mk(R + 5, "groundwire", None)])
scen("root-not-last", None, [rt(), sp()], note="W5: a parentless post that is not the last in hand is %link")
scen("root-twice", None, [sp(), rt(), rt()])
scen("claim-tip-is-root", (who, X.make_pass(ugn, cryp[0], dat, R + 1)), [mk(R + 1, "groundwire", None)])
scen("root-edited", None, [sp(), rt(edited=True)])
scen("root-text-2049", None, [sp(), mk(R, "groundwire" + "x" * 2039, None)])
scen("root-text-emptied-by-fetch", None, [sp(), mk(R, "", None)], note="what a root over 2,048 bytes looks like after the fetch layer")
scen("event-text-emptied-by-fetch", c1, [mk(E1, "", R), rt()])
scen("breach-first", None, [mk(E1, ev("breach"), R), rt()])
r = scen("two-breaches", None, [mk(E3, ev("breach"), E2), mk(E2, ev("breach"), E1), sp(), rt()]); assert r[0] == "flaw" or r[1]["rift"] == 2
scen("noclaim-ugn-not-a-point", None, [mk(E1, ev("spawn", X.en_data(2, cryp[0])), R), rt()])
scen("noclaim-ugn-identity-point", None, [mk(E1, ev("spawn", X.en_data(1, cryp[0])), R), rt()], note="small-order ugn: anyone could sign for the name")
scen("noclaim-ugn-noncanonical", None, [mk(E1, ev("spawn", X.en_data(X.p + 3, cryp[0])), R), rt()])
scen("noclaim-nym-wrong", None, [mk(E1, ev("spawn", n=".abducts"), R), rt()])
scen("noclaim-nym-differs-midchain", None, [mk(E2, ev("rekey"), E1), mk(E1, ev("spawn", n=".abducts"), R), rt()])
scen("fief-port-0", None, [mk(E1, ev("spawn", X.en_data(ugn, cryp[0], (0xcb007107, 0))), R), rt()])
scen("fief-224", None, [mk(E1, ev("spawn", X.en_data(ugn, cryp[0], (0xe0000001, 1))), R), rt()])
scen("fief-0", None, [mk(E1, ev("spawn", X.en_data(ugn, cryp[0], (0x00000001, 1))), R), rt()])
scen("fief-10-ok", None, [mk(E1, ev("spawn", X.en_data(ugn, cryp[0], (0x0a000001, 65535))), R), rt()])
scen("fief-bad-on-earlier-event-ignored", None, [mk(E2, ev("rekey"), E1), mk(E1, ev("spawn", X.en_data(ugn, cryp[0], (0x7f000001, 0))), R), rt()],
     note="fief sanity is checked on the tip only")
# --- root rule (SPEC 3.1): the root text IS the one word; event layout: blank lines or single newlines
for nm, t in [("root-capitalised-ok", "Groundwire"), ("root-upper-ok", "GROUNDWIRE"), ("root-padded-ok", " \n\tgroundwire \r\n")]:
    r = scen(nm, c1, [spawn, P("root", text=t)]); assert r == r1, nm
for nm, t in [("root-gm-groundwire", "gm groundwire"), ("root-gm-Groundwire", "gm Groundwire"), ("root-groundwire-bang", "groundwire!"),
              ("root-hashtag", "#groundwire"), ("root-groundwired", "groundwired"), ("root-groundwire-twice", "groundwire groundwire"),
              ("root-groundwire-then-word", "groundwire\ngm"), ("root-mention-groundwire", "@alice groundwire")]:
    r = scen(nm, c1, [spawn, P("root", text=t)]); assert r == ("flaw", "root-text"), nm
r = scen("spawn-single-newline-ok", c1, [P("spawn", text=T_SPAWN_1NL), root], note="the layout older tooling wrote"); assert r == r1
r = scen("spawn-crlf-blank-lines-ok", c1, [P("spawn", text=T_SPAWN.replace("\n", "\r\n")), root]); assert r == r1
got = {s["expect"]["value"] for s in SC if s["expect"]["result"] == "flaw"}
ALLFLAWS = set("count pass dat kelvin name xtr nym event-id author edited link no-event root-text root-id text ugn cry fief order op".split())
assert got == ALLFLAWS, (ALLFLAWS - got, got - ALLFLAWS)

# the fork rule (SPEC 7.1): how a shown event chain stands to the pinned one
FORK = [{"name": nm, "pin": [str(i) for i in a], "shown": [str(i) for i in b], "expect": X.relate(a, b)} for nm, a, b in [
  ("a-identical", [E1, E2, E3], [E1, E2, E3]),
  ("a-identical-life-1", [E1], [E1]),
  ("b-pin-is-prefix", [E1], [E1, E2, E3]),
  ("b-pin-is-prefix-by-one", [E1, E2], [E1, E2, E3]),
  ("c-shown-is-prefix", [E1, E2, E3], [E1]),
  ("c-shown-is-prefix-by-one", [E1, E2, E3], [E1, E2]),
  ("d-fork-at-event-1-shown-earlier-wins", [E1], [E0]),
  ("d-fork-at-event-1-shown-later-loses", [E0], [E1]),
  ("d-fork-at-event-2-shown-earlier-wins", [E1, E3], [E1, E2]),
  ("d-fork-at-event-2-shown-later-loses", [E1, E2], [E1, E3]),
  ("d-fork-at-event-3-shown-earlier-wins", [E0, E1, E3], [E0, E1, E2]),
  ("d-winner-shorter-than-loser", [E1, E2, E3], [E0]),
  ("d-loser-longer-than-winner", [E0], [E1, E2, E3]),
  ("d-winner-shorter-fork-at-event-2", [E1, E3, EF], [E1, E2]),
  ("d-only-the-first-difference-counts-wins", [E1, E2, EF], [E1, E1 + 1, EF + 5]),
  ("d-only-the-first-difference-counts-loses", [E1, E2, EF], [E1, E3, E3 + 1]),
  ("d-ids-compare-as-numbers-loses", [9], [10]),
  ("d-ids-compare-as-numbers-wins", [10], [9]),
  ("d-max-id-wins", [X.MAX_ID], [X.MAX_ID - 1]),
  ("empty-pin-empty-shown", [], []),
  ("empty-pin", [], [E1]),
  ("empty-shown", [E1], []),
]]
want = {"a": "same", "b": "ahead", "c": "behind"}
for f in FORK:
    if f["name"][:2] in ("a-", "b-", "c-"): assert f["expect"] == want[f["name"][0]], f
    if "wins" in f["name"] or "winner-shorter" in f["name"]: assert f["expect"] == "win", f
    if "loses" in f["name"] or "loser-longer" in f["name"]: assert f["expect"] == "lose", f
assert {f["expect"] for f in FORK} == {"same", "ahead", "behind", "win", "lose"}
assert all(X.relate([int(i) for i in f["shown"]], [int(i) for i in f["pin"]]) ==
           {"same": "same", "ahead": "behind", "behind": "ahead", "win": "lose", "lose": "win"}[f["expect"]] for f in FORK)

# fetch classification
NOBODY = object()
def cls(name, status, bodyobj, want, raw=None, repeat=None):
    """body: a UTF-8 string, or null (the response had no body); body_repeat {byte,count} replaces body when present."""
    if raw is NOBODY: b = None
    elif repeat is not None: b = repeat[0].encode() * repeat[1]
    else: b = raw if raw is not None else (json.dumps(bodyobj, separators=(",", ":")).encode() if bodyobj is not None else b"")
    k, v = X.read_response(want, status, b)
    e = {"name": name, "status": status, "want": str(want)}
    if repeat is not None: e["body"] = None; e["body_repeat"] = {"byte": repeat[0], "count": repeat[1]}
    else: e["body"] = None if b is None else b.decode("utf-8")
    e["expect"] = [k, v if k != "post" else "post"]
    if k == "post": e["expect_post"] = jp(v)
    return e
def rawsub(old, new, name="spawn"):
    s = json.dumps(FX[name], separators=(",", ":")).encode()
    assert s.count(old) == 1, old
    return s.replace(old, new)
def mut(name, **kw):
    b = json.loads(json.dumps(FX[name])); 
    for k, v in kw.items():
        if v is KeyError: b.pop(k, None)
        else: b[k] = v
    return b
ec = dict(FX["spawn"]["edit_control"])
FETCH = [
  cls("tweet", 200, FX["spawn"], E1), cls("tombstone", 200, TOMB, E1), cls("empty-tombstone", 200, {"__typename": "TweetTombstone", "tombstone": {}}, E1),
  cls("404-html", 404, None, E1, raw=b"<html>dog</html>"), cls("empty-object", 200, {}, E1),
  cls("429", 429, None, E1, raw=b""), cls("500-html", 500, None, E1, raw=b"<html>Fastly error</html>"), cls("400", 400, {"error": "Bad request."}, E1),
  cls("301", 301, None, E1, raw=b""), cls("transport", None, None, E1, raw=b""),
  cls("not-json", 200, None, E1, raw=b"<html>"), cls("array", 200, [], E1), cls("empty-body", 200, None, E1, raw=b""),
  cls("too-large", 200, None, E1, repeat=("a", 65537)),
  cls("wrong-id", 200, FX["spawn"], E2), cls("id-leading-zero", 200, mut("spawn", id_str="0" + str(E1)), E1),
  cls("id-2^63", 200, mut("spawn", id_str=str(1 << 63)), 1 << 63),
  cls("other-typename", 200, mut("spawn", __typename="TweetUnavailable"), E1),
  cls("no-user", 200, mut("spawn", user=KeyError), E1), cls("text-number", 200, mut("spawn", text=5), E1),
  cls("parent-null-is-toplevel", 200, mut("spawn", in_reply_to_status_id_str=None), E1),
  cls("parent-garbage", 200, mut("spawn", in_reply_to_status_id_str="12x"), E1),
  cls("no-isEdited", 200, mut("spawn", isEdited=KeyError), E1),
  cls("no-edit-control", 200, mut("spawn", edit_control=KeyError), E1),
  cls("no-conversation-count", 200, mut("spawn", conversation_count=KeyError), E1),
  cls("conversation-count-string", 200, mut("spawn", conversation_count="0"), E1),
  cls("conversation-count-float", 200, None, E1, raw=json.dumps(FX["spawn"], separators=(",", ":")).replace('"conversation_count":0', '"conversation_count":0.5').encode()),
  cls("conversation-count-negative-zero", 200, None, E1, raw=json.dumps(FX["spawn"], separators=(",", ":")).replace('"conversation_count":0', '"conversation_count":-0').encode()),
  cls("edited-is-a-post", 200, FX["edited"], E1),
  cls("no-editable-until-ok", 200, mut("spawn", edit_control={"edit_tweet_ids": [str(E1)]}), E1),
  # --- added after verification
  cls("504-no-body-is-transport", 504, None, E1, raw=NOBODY),
  cls("504-empty-body-is-transport", 504, None, E1, raw=b""),
  cls("504-with-body", 504, None, E1, raw=b"<html>Fastly error: gateway timeout</html>"),
  cls("500-no-body", 500, None, E1, raw=NOBODY),
  cls("200-no-body", 200, None, E1, raw=NOBODY),
  cls("text-2048-kept", 200, mut("spawn", text="a" * 2048), E1),
  cls("text-2049-is-empty-post", 200, mut("spawn", text="a" * 2049), E1),
  cls("text-emoji-over-limit-is-empty-post", 200, mut("spawn", text="\U0001F468\u200D\U0001F469\u200D\U0001F467\u200D\U0001F466" * 140), E1),
  cls("text-null", 200, mut("spawn", text=None), E1),
  cls("no-text", 200, mut("spawn", text=KeyError), E1),
  cls("nul-escape-at-end-of-text", 200, None, E1, raw=rawsub(b'sp7AG"', b'sp7AG\\u0000"')),
  cls("nul-escape-in-id", 200, None, E1, raw=rawsub(b'"id_str":"2000000000000000111"', b'"id_str":"2000000000000000111\\u0000"')),
  cls("nul-escape-in-unused-field", 200, None, E1, raw=rawsub(b'"lang":"en"', b'"lang":"e\\u0000n"')),
  cls("nul-raw-byte", 200, None, E1, raw=rawsub(b'"lang":"en"', b'"lang":"e\x00n"')),
  cls("nan", 200, None, E1, raw=rawsub(b'"favorite_count":0', b'"favorite_count":NaN')),
  cls("infinity", 200, None, E1, raw=rawsub(b'"favorite_count":0', b'"favorite_count":-Infinity')),
  cls("lone-surrogate-in-name", 200, None, E1, raw=rawsub(b'"name":"Alice"', b'"name":"\\ud800"')),
  cls("lone-surrogate-in-unused-field", 200, None, E1, raw=rawsub(b'"lang":"en"', b'"lang":"\\udc00"')),
  cls("surrogate-pair-in-name-ok", 200, None, E1, raw=rawsub(b'"name":"Alice"', b'"name":"\\ud83d\\ude00"')),
  cls("until-13-digits", 200, None, E1, raw=rawsub(b'"editable_until_msecs":"1796036723000"', b'"editable_until_msecs":"9999999999999"')),
  cls("until-14-digits-is-0", 200, None, E1, raw=rawsub(b'"editable_until_msecs":"1796036723000"', b'"editable_until_msecs":"10000000000000"')),
  cls("until-leading-zero-is-0", 200, None, E1, raw=rawsub(b'"editable_until_msecs":"1796036723000"', b'"editable_until_msecs":"0123"')),
  cls("until-zero", 200, None, E1, raw=rawsub(b'"editable_until_msecs":"1796036723000"', b'"editable_until_msecs":"0"')),
  cls("until-nondigit-is-0", 200, None, E1, raw=rawsub(b'"editable_until_msecs":"1796036723000"', b'"editable_until_msecs":"12x"')),
  cls("until-number-is-0", 200, None, E1, raw=rawsub(b'"editable_until_msecs":"1796036723000"', b'"editable_until_msecs":1796036723000')),
  cls("handle-65-is-empty", 200, None, E1, raw=rawsub(b'"screen_name":"alice"', b'"screen_name":"' + b"a" * 65 + b'"')),
  cls("name-257-is-empty", 200, None, E1, raw=rawsub(b'"name":"Alice"', b'"name":"' + b"a" * 257 + b'"')),
  cls("created-33-is-empty", 200, None, E1, raw=rawsub(b'"created_at":"2026-11-30T10:05:23.000Z"', b'"created_at":"' + b"a" * 33 + b'"')),
  cls("typename-33", 200, mut("spawn", __typename="T" * 33), E1),
  cls("user-id-zero", 200, None, E1, raw=rawsub(b'"id_str":"42"', b'"id_str":"0"')),
  cls("user-id-2^63", 200, None, E1, raw=rawsub(b'"id_str":"42"', b'"id_str":"9223372036854775808"')),
  cls("isEdited-only", 200, None, E1, raw=rawsub(b'"isEdited":false', b'"isEdited":true')),
  cls("edit-ids-other", 200, None, E1, raw=rawsub(b'"edit_tweet_ids":["2000000000000000111"]', b'"edit_tweet_ids":["2000000000000000110"]')),
  cls("edit-ids-empty", 200, None, E1, raw=rawsub(b'"edit_tweet_ids":["2000000000000000111"]', b'"edit_tweet_ids":[]')),
  cls("conversation-count-10-digits", 200, None, E1, raw=rawsub(b'"conversation_count":0', b'"conversation_count":9999999999')),
  cls("conversation-count-11-digits", 200, None, E1, raw=rawsub(b'"conversation_count":0', b'"conversation_count":10000000000')),
  cls("duplicate-key-last-wins", 200, None, E1, raw=rawsub(b'"conversation_count":0', b'"conversation_count":0,"conversation_count":7')),
  cls("trailing-garbage", 200, None, E1, raw=json.dumps(FX["spawn"], separators=(",", ":")).encode() + b"x"),
  cls("204", 204, None, E1, raw=b""), cls("403", 403, None, E1, raw=b""), cls("599", 599, None, E1, raw=b"x"), cls("600", 600, None, E1, raw=b"x"),
  cls("404-with-tweet-body", 404, FX["spawn"], E1),
  cls("tombstone-with-tweet-fields", 200, mut("spawn", __typename="TweetTombstone"), E1),
]
for f in FETCH:
    for g in ("edited-is-a-post", "parent-null-is-toplevel", "no-editable-until-ok"):
        if f["name"] == g: assert "expect_post" in f
assert [f for f in FETCH if f["name"] == "text-2049-is-empty-post"][0]["expect_post"]["text"] == ""
k, pe = X.post_of(FX["edited"], E1); assert pe["edited"]
# codec vectors
ids = [20, 1234567890123456789, 2127343225924902936, R, X.MAX_ID]
DAT = [{"id": str(i), "dat": hx(X.make_dat(1, i)), "bits": X.make_dat(1, i).bit_length()} for i in ids]
DATBAD = [{"name": nm, "dat": hx(v)} for nm, v in [
  ("zero", 0), ("id-zero", X.make_dat(1, 0)), ("id-2^63", X.make_dat(1, 1 << 63)), ("id-2^64-1", X.make_dat(1, (1 << 64) - 1)),
  ("wrong-domain-y", X.can0([X.mat(ord("y")), X.mat(1), X.mat(R)])), ("trailing-bit", X.make_dat(1, R) | (1 << X.make_dat(1, R).bit_length())),
  ("two-items", X.can0([X.mat(X.DOM), X.mat(1)])), ("bex-40", 1 << 40), ("bex-4000", 1 << 4000), ("mat-x-only", 0x1e38)]]
for e in DATBAD: assert X.parse_dat(int(e["dat"], 16)) is None, e
assert X.parse_dat(X.make_dat(2, R)) == (2, R)
B62V = [{"value": hx(v), "length": L, "text": X.b62_encode(v, L)} for v, L in [
  (0, 88), (1, 88), (61, 88), (62, 88), ((1 << 520) - 1, 88), (0, 96), (1, 96), ((1 << 568) - 1, 96),
  (int.from_bytes(bytes(range(1, 66)), "little"), 88), (int.from_bytes(bytes(range(1, 72)), "little"), 96)]]
DATA = [
  {"name": "no-fief", "ugn": hx(ugn), "cry": hx(cryp[0]), "fief": None, "text": d1},
  {"name": "fief", "ugn": hx(ugn), "cry": hx(cryp[0]), "fief": {"ip": "203.0.113.7", "ip_num": FIEF[0], "port": FIEF[1]}, "text": d1f},
  {"name": "fief-low-port", "ugn": hx(ugn), "cry": hx(cryp[0]), "fief": {"ip": "1.2.3.4", "ip_num": 0x01020304, "port": 1}, "text": X.en_data(ugn, cryp[0], (0x01020304, 1))},
  {"name": "small-values", "ugn": hx(1), "cry": hx(1), "fief": None, "text": X.en_data(1, 1)},
]
for e in DATA:
    f = e["fief"]; assert X.de_data(e["text"]) == (int(e["ugn"], 16), int(e["cry"], 16), None if f is None else (f["ip_num"], f["port"]))
v88 = X.b62_decode(d1); v96 = X.b62_decode(d1f)
DATABAD = [{"name": nm, "text": t} for nm, t in [
  ("len-87", d1[1:]), ("len-89", "0" + d1), ("len-95", d1f[1:]), ("len-97", "0" + d1f), ("empty", ""),
  ("bad-char-dash", d1[:-1] + "-"), ("bad-char-space", d1[:40] + " " + d1[41:]),
  ("88-with-flag-1", X.b62_encode(v88 | 1, 88)), ("96-with-flag-0", X.b62_encode(v96 & ~1, 96)),
  ("flag-2-sponsor-reserved", X.b62_encode(v88 | 2, 88)), ("flag-0x80", X.b62_encode(v88 | 0x80, 88)),
  ("88-overflow", "z" * 88), ("96-overflow", "z" * 96)]]
for e in DATABAD: assert X.de_data(e["text"]) is None, e
IDS = [{"text": t, "expect": (None if X.parse_id(t) is None else str(X.parse_id(t)))} for t in
       ["20", "1234567890123456789", "9223372036854775807", "9223372036854775808", "18446744073709551615", "0", "007", "", "12a", "-1", "1.5", " 20", "20 ", "12345678901234567890"]]
TOK = [{"text": t, "expect": X.tokens(t)} for t in
       ["a b", " a\n\nb\tc\r\n", "@bob a b c", "@bob @carol x", "a @bob", "@waytoolonghandle_x a", "café a", "a​b", "", "@bob"]]
GW_YES = ["groundwire", "Groundwire", "GROUNDWIRE", "gRoUnDwIrE", " groundwire", "groundwire ", "\ngroundwire\n", "\r\n\t Groundwire \t\r\n",
          "groundwire\n\n\n", " " * 2038 + "groundwire", "groundwire" + "\n" * 2038]
GW_NO = ["gm groundwire", "gm Groundwire", "groundwire gm", "groundwire!", "GROUNDWIRE!", "#groundwire", "#GroundWire", "groundwired", "groundwir",
         "ground wire", "ground\nwire", "groundwire groundwire", "groundwire\ngroundwire", "@alice groundwire", "groundwire https://t.co/abc",
         "https://t.co/abc", "grоundwire", "groundwire\u00a0", "\u00a0groundwire", "groundwire\u200b", "groundwire\x0b", "\x0cgroundwire",
         "groundwire.", "\"groundwire\"", "", " ", "\n", " " * 2039 + "groundwire", "groundwire" + " " * 2039]
GW = [{"text": t, "expect": X.has_groundwire(t)} for t in GW_YES + GW_NO]
assert [e["expect"] for e in GW] == [True] * len(GW_YES) + [False] * len(GW_NO), [e["text"] for e, w in zip(GW, [True] * len(GW_YES) + [False] * len(GW_NO)) if e["expect"] != w]
O8 = int.from_bytes(bytes.fromhex("c7176a703d4dd84fba3c0b760d10670f2a2053fa2c39ccc64ec7fd7792ac037a"), "little")
CURVE = [{"name": nm, "ugn": hx(v), "on_curve": X.on_curve(v), "fig": (None if X.fig(v, dat) is None else hx(X.fig(v, dat)))} for nm, v in [
  ("zero (order 4)", 0), ("identity (order 1)", 1), ("not a point", 2), ("not a point 0xaa", 0xaa), ("test ugn", ugn), ("test cry", cryp[0]),
  ("33 bytes", 1 << 256), ("y = -1 (order 2)", X.p - 1), ("order 8", O8), ("order 8, sign bit", O8 | (1 << 255)),
  ("y = p (non-canonical 0)", X.p), ("y = p+1 (non-canonical identity)", X.p + 1), ("y = 2^255-1 (non-canonical)", (1 << 255) - 1),
  ("y = p+1, sign bit", (X.p + 1) | (1 << 255)), ("2^256-1", (1 << 256) - 1), ("identity, sign bit", 1 | (1 << 255)),
  ("base point", X.enc(X.B)), ("y = p+3 (non-canonical, a point mod p)", X.p + 3)]]
assert [c["on_curve"] for c in CURVE] == [False, False, False, False, True, True] + [False] * 10 + [True, False], [c["on_curve"] for c in CURVE]
out = {
  "about": "%x v1 shared test vectors. Generated by design/ref/gen.py from design/ref/xref.py; every entry is reproduced by the reference Hoon under `urbit eval` (design/ref/mkcheck.py writes design/ref/check.hoon). fork entries: pin and shown are event-id chains (event 1 first) of one comet, expect is how the shown chain stands to the pinned one (SPEC 7.1). fetch entries: body is a UTF-8 string, or null when the response had no body; when body_repeat {byte,count} is present the body is that byte repeated count times; expect is [class, why] and for a post expect_post holds every field. All key material here is TEST-ONLY.",
  "constants": {"dom": "x", "kelvin": 1, "max_id": str(X.MAX_ID), "max_events": X.MAX_EVENTS, "max_pass_bytes": X.MAX_PASS_BYTES,
                "max_text_bytes": X.MAX_TEXT, "max_body_bytes": X.MAX_BODY, "canary_id": "20", "data_len": {"no_fief": 88, "fief": 96},
                "max_until_digits": 13, "max_typename_bytes": 32, "max_handle_bytes": 64, "max_name_bytes": 256, "max_created_bytes": 32,
                "max_reply_count_digits": 10,
                "b62_alphabet": X.B62, "tld_words": X.TLD_WORDS},
  "dat": DAT, "dat_reject": DATBAD, "dat_foreign_kelvin": {"dat": hx(X.make_dat(2, R)), "kelvin": 2, "id": str(R)},
  "base62": B62V, "data": DATA, "data_reject": DATABAD, "parse_id": IDS, "tokens": TOK, "has_groundwire": GW, "on_curve": CURVE,
  "identity": {
    "note": "deterministic test identity. Each seed atom is (shax 'label'): the sha256 digest of the ASCII label, digest bytes little-endian. sgn label 'xgw-vector-sgn-%d'; cry labels 'xgw-vector-cry-1' .. '-4' (the fourth is the fork branch's). ugn = pub:(luck:ed sgn-seed), cry = pub:(luck:ed cry-seed). ring and feed: SPEC 4.1." % n,
    "root_id": str(R), "dat": hx(dat), "sgn_seed": hx(sgn), "ugn": hx(ugn),
    "who": patp(who), "who_hex": hx(who), "nym": nym,
    "life1": {"tip": str(E1), "cry_seed": hx(crys[0]), "cry": hx(cryp[0]), "ring": hx(ring1), "pass": hx(pas1), "pass_bytes": (pas1.bit_length() + 7)//8,
              "data": d1, "data_with_fief": d1f, "spawn_text": T_SPAWN, "spawn_text_len": len(T_SPAWN), "spawn_text_single_newline": T_SPAWN_1NL,
              "feed": feed(who, 0, 1, ring1), "feed_life": 1, "feed_rift": 0},
    "life3": {"tip": str(E3), "chain": [str(E1), str(E2), str(E3)], "cry_seed": hx(crys[2]), "cry": hx(cryp[2]), "ring": hx(ring3), "pass": hx(pas3),
              "pass_bytes": (pas3.bit_length() + 7)//8, "rekey_text": T_REKEY, "breach_text": T_BREACH,
              "feed": feed(who, 1, 3, ring3), "feed_life": 3, "feed_rift": 1},
    "fork": {"note": "a second %spawn reply to the root, posted EARLIER (a lower id) than life1's, with the same signing key and another messaging key: the same comet, another chain. The fork rule (SPEC 7.1) makes this branch the canonical one.",
             "tip": str(E0), "chain": [str(E0)], "cry_seed": hx(crys[3]), "cry": hx(cryp[3]), "ring": hx(ring0), "pass": hx(pas0),
             "pass_bytes": (pas0.bit_length() + 7)//8, "data": d0, "spawn_text": T_SPAWN_EARLY,
             "feed": feed(who, 0, 1, ring0), "feed_life": 1, "feed_rift": 0},
    "point_fork": {"rift": 0, "life": 1, "keys": {"1": {"crypto_suite": 2, "pass": hx(pas0)}}, "sponsor": None, "fief": None},
    "point_life1": {"rift": 0, "life": 1, "keys": {"1": {"crypto_suite": 2, "pass": hx(pas1)}}, "sponsor": None, "fief": None},
    "point_life3": {"rift": 1, "life": 3, "keys": {"3": {"crypto_suite": 2, "pass": hx(pas3)}}, "sponsor": patp(who), "fief": {"if": "203.0.113.7", "port": 31337}},
  },
  "fixtures": FX, "walk": SC, "fork": FORK, "fetch": FETCH,
}
def _dump_vectors(): return json.dumps(out, indent=1, ensure_ascii=False)
def _dump_fixture(v): return json.dumps(v, separators=(",", ":"), ensure_ascii=False)
def main(argv):
    vec = os.path.join(REPO, "vectors", "vectors.json")
    fix = os.path.join(REPO, "vectors", "fixtures")
    want = {vec: _dump_vectors()}
    for k, v in FX.items():
        want[os.path.join(fix, k + ".json")] = _dump_fixture(v)
    if "--write" in argv:
        os.makedirs(fix, exist_ok=True)
        for path, text in want.items():
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text)
        print("gen_vectors: wrote %d files (%d walk scenarios, %d fetch cases)" % (len(want), len(SC), len(FETCH)))
        return 0
    bad = []
    for path, text in want.items():
        try:
            with open(path, encoding="utf-8") as fh:
                if fh.read() != text:
                    bad.append(os.path.relpath(path, REPO))
        except OSError:
            bad.append(os.path.relpath(path, REPO) + " (missing)")
    if bad:
        print("gen_vectors: DIFFERENT from what the twin generates: " + ", ".join(bad))
        return 1
    print("gen_vectors: %d files match (%d walk scenarios, %d fetch cases)" % (len(want), len(SC), len(FETCH)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
