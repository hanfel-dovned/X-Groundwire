#!/usr/bin/env python3
"""Tier 0: run the Hoon libraries against vectors/vectors.json under `urbit eval` / `gw-vere eval`. No ship.

The pure libraries (desk/sur/x, lib/x-codec, x-post, x-verify) are pasted into ONE expression together with the
vendored mnemonyms library and its word list: their `/-` `/+` lines are stripped and the files are chained
with `=>`.  Every entry of vectors.json becomes one `[name ?]` check; the run prints
`[total=N failed=<|names|>]`.  The same bundle answers `check_chain`, which `xgw finalize` uses to ask the Hoon
verifier about the very posts it just fetched.

  python3 tools/evalcheck.py            all vectors                    exit 0 pass, 1 fail, 77 no binary
  python3 tools/evalcheck.py --core     also compile lib/x-core on top of the bundle
  python3 tools/evalcheck.py --emit F   write the generated expression to F and stop

The binary: $XGW_EVAL, else the installed release's gw-vere, else `urbit` / `gw-vere` on PATH, else a
sibling `vere/zig-out/*/urbit` build.  It cannot check any `:jael` domain mold (CONTRACT 3.5): that is
desk/tests/kernel.hoon on a real ship.  Generalised from the design reference `mkcheck.py`.
"""
import glob
import json
import os
import re
import shutil
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIBS = ["desk/sur/x.hoon", "desk/lib/x-codec.hoon", "desk/lib/x-post.hoon", "desk/lib/x-verify.hoon"]
CORE = "desk/lib/x-core.hoon"
MNE = "vendor/lib/mnemonyms.hoon"
WORDS = "vendor/fil/wordlists/english.txt"
NYM_OF = "=/  nym-of  |=(w=@p `(unit @t)`(mole |.((de:ship:~(. me [.y 128 english]) w))))\n"
SKIP = 77


def find_binary():
    cands = [os.environ.get("XGW_EVAL")]
    home = os.environ.get("XGW_HOME") or os.path.join(os.path.expanduser("~"), ".x-groundwire")
    cands += sorted(glob.glob(os.path.join(home, "release", "*", "gw-vere")), reverse=True)
    cands += [shutil.which("urbit"), shutil.which("gw-vere")]
    cands += sorted(glob.glob(os.path.join(os.path.dirname(REPO), "vere", "zig-out", "*", "urbit")))
    for c in cands:
        if c and os.path.isfile(c) and os.access(c, os.X_OK):
            return c
    return None


def ux(n):
    if isinstance(n, str):
        n = int(n, 16)
    h = "%x" % n
    g = []
    while len(h) > 4:
        g.insert(0, h[-4:])
        h = h[:-4]
    return "0x" + ".".join([h] + g)


def ud(n):
    s = str(int(n))
    out = []
    while len(s) > 3:
        out.insert(0, s[-3:])
        s = s[:-3]
    return ".".join([s] + out)


def cord(s):
    b = s.encode("utf-8")
    return "`@t`" + ux(int.from_bytes(b, "little")) if b else "''"


def unit(x):
    return "~" if x is None else "[~ %s]" % x


def patp(n):
    sys.path.insert(0, os.path.join(REPO, "tools"))
    from xgw import obphon
    return obphon.num_to_patp(n)


def _read(rel):
    with open(os.path.join(REPO, rel), encoding="utf-8") as fh:
        return fh.read()


def lib(rel):
    src = _read(rel)
    return "=>\n" + "\n".join(l for l in src.split("\n") if not re.match(r"^/[-+=*] ", l)).rstrip("\n") + "\n"


def mne_prelude():
    """The mnemonyms library as =>-chained cores, then the word list as a (list @t)."""
    out = []
    for line in _read(MNE).rstrip("\n").split("\n"):
        if line == "|%":
            out.append("=>")
        out.append(line)
    words = _read(WORDS).split()
    if len(words) != 2048 or any(not re.match(r"[a-z]{1,16}\Z", w) for w in words):
        raise RuntimeError("the vendored word list is not 2048 lowercase words")
    out.append("=/  english=(list @t)")
    out.append("  :~  " + "\n      ".join("'%s'" % w for w in words))
    out.append("  ==")
    return "\n".join(out) + "\n"


def bundle(core=False):
    return "".join(lib(l) for l in LIBS) + mne_prelude() + (lib(CORE) if core else "") + NYM_OF


def post(q):
    return "[%s %s %s %s %s %s %s %s %s %s]" % (
        ud(q["id"]), ud(q["author"]), cord(q["handle"]), cord(q["name"]), cord(q["text"]),
        unit(None if q["parent"] is None else ud(q["parent"])), "&" if q["edited"] else "|", ud(q["replies"]),
        ud(q["until"]), cord(q["created"]))


def proof_expr(who_p, pas, nym, life, rift, fief, sponsor_p, author, handle, name, root, tip, chain, replies, until,
               created):
    pon = "[%s %s (my [%s [2 %s]] ~) %s %s]" % (
        ud(rift), ud(life), ud(life), ux(pas), unit(sponsor_p),
        "~" if fief is None else "[~ %%if `@if`%s %s]" % (ux(fief[0]), ud(fief[1])))
    return "[%s %s %s %s %s %s %s %s %s `(list @ud)`~[%s] %s %s %s]" % (
        who_p, ux(pas), cord(nym), pon, ud(author), cord(handle), cord(name), ud(root), ud(tip),
        " ".join(ud(c) for c in chain), ud(replies), ud(until), cord(created))


def vector_checks(V):
    T = []

    def t(name, expr):
        T.append("[%s %s]" % (cord(name), expr))
    for e in V["dat"]:
        t("dat-" + e["id"], "&(=(%s (make-dat 1 %s)) =(`[1 %s] (parse-dat %s)))"
          % (ux(e["dat"]), ud(e["id"]), ud(e["id"]), ux(e["dat"])))
    for e in V["dat_reject"]:
        t("datbad-" + e["name"], "=(~ (parse-dat %s))" % ux(e["dat"]))
    fk = V["dat_foreign_kelvin"]
    t("dat-kelvin2", "=(`[2 %s] (parse-dat %s))" % (ud(fk["id"]), ux(fk["dat"])))
    for i, e in enumerate(V["base62"]):
        t("b62-%d" % i, "&(=(`%s (b62-encode %s %s)) =(`%s (b62-decode %s)))"
          % (cord(e["text"]), ux(e["value"]), ud(e["length"]), ux(e["value"]), cord(e["text"])))

    def data(e):
        f = e["fief"]
        return "[%s %s %s]" % (ux(e["ugn"]), ux(e["cry"]),
                               "~" if f is None else "[~ `@if`%s %s]" % (ux(f["ip_num"]), ud(f["port"])))
    for e in V["data"]:
        t("data-" + e["name"], "&(=(%s (en-data %s)) =(`%s (de-data %s)))"
          % (cord(e["text"]), data(e), data(e), cord(e["text"])))
    for e in V["data_reject"]:
        t("databad-" + e["name"], "=(~ (de-data %s))" % cord(e["text"]))
    for e in V["parse_id"]:
        t("id-" + e["text"], "=(%s (parse-id %s))"
          % (unit(None if e["expect"] is None else ud(e["expect"])), cord(e["text"])))
    for i, e in enumerate(V["tokens"]):
        if e["expect"] is None:
            ex = "~"
        elif e["expect"]:
            ex = "[~ `(list @t)`~[%s]]" % " ".join(cord(x) for x in e["expect"])
        else:
            ex = "[~ ~]"
        t("tok-%d" % i, "=(%s (tokens %s))" % (ex, cord(e["text"])))
    for i, e in enumerate(V["has_groundwire"]):
        t("gw-%d" % i, "=(%s (has-groundwire %s))" % ("&" if e["expect"] else "|", cord(e["text"])))
    I = V["identity"]
    for i, e in enumerate(V["on_curve"]):
        t("curve-%d" % i, "=(%s (on-curve %s))" % ("&" if e["on_curve"] else "|", ux(e["ugn"])))
        t("curve-fig-%d" % i, "=(%s (fig %s %s))"
          % ("~" if e["fig"] is None else "[~ `@p`%s]" % ux(e["fig"]), ux(e["ugn"]), ux(I["dat"])))
    for L in ("life1", "life3"):
        d = I[L]
        t("id-%s-nol" % L, "=(%s pub:ex:(nol:nu:cric:crypto %s))" % (ux(d["pass"]), ux(d["ring"])))
        t("id-%s-kfig" % L, "=(%s `@`fig:ex:(com:nu:cric:crypto %s))" % (ux(I["who_hex"]), ux(d["pass"])))
        t("id-%s-split" % L, "=(`[%s %s %s %s] (split-pass %s))"
          % (ux(I["ugn"]), ux(d["cry"]), ux(I["dat"]), ud(d["tip"]), ux(d["pass"])))
        t("id-%s-feed" % L, "=([[%%2 ~] %s %s [[%s %s] ~]] (cue (slav %%uw '%s')))"
          % (ux(I["who_hex"]), ud(d["feed_rift"]), ud(d["feed_life"]), ux(d["ring"]), d["feed"]))
    t("id-fig", "=(`%s (fig %s %s))" % (I["who"], ux(I["ugn"]), ux(I["dat"])))
    t("id-nym", "=(`%s (nym-of %s))" % (cord(I["nym"]), I["who"]))
    t("id-spawn-text", "=(%s (event-text %%spawn %s %s))"
      % (cord(I["life1"]["spawn_text"]), cord(I["nym"]), cord(I["life1"]["data"])))
    t("id-spawn-text-single-newline", "&(?=(^ (parse-event %s)) =((parse-event %s) (parse-event %s)))"
      % (cord(I["life1"]["spawn_text_single_newline"]), cord(I["life1"]["spawn_text_single_newline"]),
         cord(I["life1"]["spawn_text"])))
    for s in V["walk"]:
        cla = "~" if s["claim"] is None else "[~ %s %s]" % (s["claim"]["who"], ux(s["claim"]["pass"]))
        pl = "~[%s]" % " ".join(post(q) for q in s["posts_tip_first"]) if s["posts_tip_first"] else "~"
        call = "(walk %s `(list post)`%s nym-of %s)" % (cla, pl, "&" if s["test_mode"] else "|")
        e = s["expect"]
        if e["result"] == "flaw":
            ex = "=([%%| %%%s] %s)" % (e["value"], call)
        elif e["result"] == "need":
            ex = "=([%%& %%| %s] %s)" % (ud(e["value"]), call)
        else:
            f = e["fief"]
            prf = proof_expr(e["who"], e["pass"], e["nym"], e["life"], e["rift"],
                             None if f is None else (f["ip"], f["port"]), e["sponsor"], e["author"], e["handle"],
                             e["name"], e["root"], e["tip"], e["chain"], e["replies"], e["until"], e["created"])
            ex = "=([%%& %%& `proof`%s] %s)" % (prf, call)
        t("walk-" + s["name"], ex)
    def ids(l):
        return "`(list @ud)`~[%s]" % " ".join(ud(i) for i in l) if l else "`(list @ud)`~"
    for f in V["fork"]:
        t("fork-" + f["name"], "=(%%%s (relate %s %s))" % (f["expect"], ids(f["pin"]), ids(f["shown"])))
    for L in ("fork",):
        d = I[L]
        t("id-%s-nol" % L, "=(%s pub:ex:(nol:nu:cric:crypto %s))" % (ux(d["pass"]), ux(d["ring"])))
        t("id-%s-kfig" % L, "=(%s `@`fig:ex:(com:nu:cric:crypto %s))" % (ux(I["who_hex"]), ux(d["pass"])))
        t("id-%s-split" % L, "=(`[%s %s %s %s] (split-pass %s))"
          % (ux(I["ugn"]), ux(d["cry"]), ux(I["dat"]), ud(d["tip"]), ux(d["pass"])))
        t("id-%s-feed" % L, "=([[%%2 ~] %s %s [[%s %s] ~]] (cue (slav %%uw '%s')))"
          % (ux(I["who_hex"]), ud(d["feed_rift"]), ud(d["feed_life"]), ux(d["ring"]), d["feed"]))
    for f in V["fetch"]:
        if f["status"] is None:
            continue                                     # transport failure: no HTTP answer to classify
        if "body_repeat" in f:
            b = f["body_repeat"]["byte"].encode("utf-8") * f["body_repeat"]["count"]
        else:
            b = None if f["body"] is None else f["body"].encode("utf-8")
        octs = "~" if b is None else "[~ %s %s]" % (ud(len(b)), ux(int.from_bytes(b, "little")) if b else "0x0")
        call = "(read-body %s %s %s)" % (ud(f["want"]), ud(f["status"]), octs)
        k, v = f["expect"]
        if k == "post":
            t("fetch-" + f["name"], "=(`fetched`[%%post %s] %s)" % (post(f["expect_post"]), call))
        else:
            t("fetch-" + f["name"], "=([%%%s %%%s] %s)" % (k, v, call))
    t("resp-progress", "=(~ (read-response 5 [%progress [200 ~] 0 ~ ~]))")
    t("resp-cancel", "=(`[%retry %transport] (read-response 5 [%cancel ~]))")
    t("resp-504-no-file", "=(`[%retry %transport] (read-response 5 [%finished [504 ~] ~]))")
    t("resp-404", "=(`[%gone %not-found] (read-response 5 [%finished [404 ~] ~]))")
    t("resp-200-empty-object",
      "=(`[%junk %empty-object] (read-response 5 [%finished [200 ~] `['application/json' [2 '{}']]]))")
    return T


def vectors_expr(V, core=False):
    T = vector_checks(V)
    return (bundle(core) + "=/  res=(list [@t ?])\n  :~  " + "\n      ".join(T) + "\n  ==\n"
            "[total=(lent res) failed=(turn (skip res |=([@t ok=?] ok)) |=([n=@t ?] n))]\n"), len(T)


def run_eval(binary, expr, timeout=900):
    r = subprocess.run([binary, "eval"], input=expr.encode("utf-8"), stdin=None, capture_output=True,
                       timeout=timeout)
    return re.sub(r"\x1b\[[0-9;]*m", "", r.stdout.decode("utf-8", "replace")).replace("\r", "")


def run_vectors(binary=None, core=False):
    """-> (total, failed names, raw tail) or None when there is no binary."""
    binary = binary or find_binary()
    if binary is None:
        return None
    with open(os.path.join(REPO, "vectors", "vectors.json"), encoding="utf-8") as fh:
        V = json.load(fh)
    expr, n = vectors_expr(V, core)
    out = run_eval(binary, expr)
    m = re.search(r"\[total=([0-9.]+)\s+failed=<\|(.*?)\|>\]", out, re.S)
    if not m:
        return (0, ["<the bundle did not evaluate>"], out[-1500:])
    total = int(m.group(1).replace(".", ""))
    failed = m.group(2).split()
    if total != n:
        failed.append("<%d checks were built, %d ran>" % (n, total))
    return (total, failed, out[-300:])


def check_chain(claim, posts, test, proof, binary=None, timeout=300):
    """Does the Hoon `walk` give exactly `proof` for these posts?  True / False / None (could not run).

    claim: None or (who, pass) as ints.  posts: dicts as xgw.xapi returns them, TIP FIRST.
    proof: the dict xgw.verify.walk returns (extra keys ignored)."""
    binary = binary or find_binary()
    if binary is None:
        return None
    try:
        cla = "~" if claim is None else "[~ %s %s]" % (patp(claim[0]), ux(claim[1]))
        prf = proof_expr(patp(proof["who"]), proof["pas"], proof["nym"], proof["life"], proof["rift"], proof["fief"],
                         None if proof["sponsor"] is None else patp(proof["sponsor"]), proof["author"],
                         proof["handle"], proof["name"], proof["root"], proof["tip"], proof["chain"],
                         proof["replies"], proof["until"], proof["created"])
        expr = (bundle() + "?:  =([%%& %%& `proof`%s] (walk %s `(list post)`~[%s] nym-of %s))\n"
                "  %%xgw-agree\n%%xgw-differ\n" % (prf, cla, " ".join(post(q) for q in posts), "&" if test else "|"))
        out = run_eval(binary, expr, timeout)
    except Exception:
        return None
    if "%xgw-agree" in out:
        return True
    if "%xgw-differ" in out:
        return False
    return None


def main(argv):
    core = "--core" in argv
    if "--emit" in argv:
        with open(os.path.join(REPO, "vectors", "vectors.json"), encoding="utf-8") as fh:
            expr, n = vectors_expr(json.load(fh), core)
        with open(argv[argv.index("--emit") + 1], "w", encoding="utf-8") as fh:
            fh.write(expr)
        print("evalcheck: wrote %d checks" % n)
        return 0
    binary = find_binary()
    if binary is None:
        print("evalcheck: SKIPPED, no `urbit` or `gw-vere` binary (set XGW_EVAL, or run ./xgw setup)")
        return SKIP
    total, failed, tail = run_vectors(binary, core)
    print("evalcheck: [total=%d failed=<|%s|>]%s" % (total, " ".join(failed), " (with x-core)" if core else ""))
    if failed:
        print(tail)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
