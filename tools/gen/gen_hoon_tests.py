#!/usr/bin/env python3
"""Generate desk/tests/lib/x-{codec,post,verify}.hoon from vectors.json + fixtures.

usage: gen_hoon_tests.py [<vectors.json> <fixtures dir> <out dir>] [--selfcheck FILE]
With no paths (run from a checkout, as tools/gen/gen_hoon_tests.py) it reads vectors/ and writes desk/tests/lib/.
Every vector value is embedded as a Hoon literal (no file IO at test time).
Expected posts for the fixture files come from the Python twin: tools/xgw when this file sits in a
checkout's tools/gen/, else the design reference twin (xref.py) it was first written against.
"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
if os.path.isdir(os.path.join(REPO, "tools", "xgw")):
    sys.path.insert(0, os.path.join(REPO, "tools"))
    from xgw import codec as _codec, verify as _verify, xapi as _xapi
    class _Twin:
        def __getattr__(self, name):
            for mod in (_codec, _verify, _xapi):
                if hasattr(mod, name): return getattr(mod, name)
            raise AttributeError(name)
    X = _Twin()
else:
    sys.path.insert(0, os.path.join(HERE, "..", "..", "design", "ref"))
    import xref as X

_pos = [a for i, a in enumerate(sys.argv[1:], 1) if not a.startswith("--") and sys.argv[i - 1] != "--selfcheck"]
if not _pos: _pos = [os.path.join(REPO, "vectors", "vectors.json"), os.path.join(REPO, "vectors", "fixtures"), os.path.join(REPO, "desk", "tests", "lib")]
VPATH, FIXDIR, OUT = _pos
V = json.load(open(VPATH))
LITS = []                                   # (literal, bytes) pairs for the cord self-check

def ux(n):
    if isinstance(n, str): n = int(n, 16)
    h = "%x" % n; g = []
    while len(h) > 4: g.insert(0, h[-4:]); h = h[:-4]
    return "0x" + ".".join([h] + g)
def ud(n):
    s = str(int(n)); out = []
    while len(s) > 3: out.insert(0, s[-3:]); s = s[:-3]
    return ".".join([s] + out)
def cord(s):
    b = s.encode("utf-8") if isinstance(s, str) else bytes(s)
    if not b: return "''"
    out = []
    for c in b:
        if c == 0x27: out.append("\\'")
        elif c == 0x5c: out.append("\\\\")
        elif 0x20 <= c <= 0x7e: out.append(chr(c))
        else: out.append("\\%02x" % c)
    lit = "'" + "".join(out) + "'"
    LITS.append((lit, b))
    return lit
def unit(x): return "~" if x is None else "[~ %s]" % x
def loob(b): return "&" if b else "|"
def ipv4(n): return "." + ".".join(str((n >> s) & 255) for s in (24, 16, 8, 0))
def post(q):
    return "[%s %s %s %s %s %s %s %s %s %s]" % (
        ud(q["id"]), ud(q["author"]), cord(q["handle"]), cord(q["name"]), cord(q["text"]),
        unit(None if q["parent"] is None else ud(q["parent"])), loob(q["edited"]),
        ud(q["replies"]), ud(q["until"]), cord(q["created"]))
def fetched(k, v):
    if k == "post": return "[%%post %s]" % post(v)
    return "[%%%s %%%s]" % (k, v)

HEAD = """::  tests/lib/%s.hoon: %s
::
::    GENERATED from vectors/vectors.json%s -- do not edit by hand.
::    every vector value is embedded below; nothing is read at test time.
::    each +test-* arm yields the NAMES of the vectors that failed; the
::    +test-teeth-* arms corrupt a vector and require the check to fail.
::
"""
COMMON = """++  fails
  |=  res=(list [nam=@t ok=?])
  ^-  (list @t)
  (murn res |=([nam=@t ok=?] ?:(ok ~ `nam)))
++  none
  |=  res=(list [nam=@t ok=?])
  ^-  tang
  ?~  res  ['no vectors' ~]
  (expect-eq !>(`(list @t)`~) !>((fails res)))
++  all-false
  |=  res=(list [nam=@t ok=?])
  ^-  tang
  ?~  res  ['no vectors' ~]
  (expect-eq !>(`(list @t)`~) !>((murn res |=([nam=@t ok=?] ?:(ok `nam ~)))))
"""
def lst(typ, items, ind="  "):
    """a tall :~ list cast to (list typ)"""
    if not items: return "%s`(list %s)`~\n" % (ind, typ)
    s = "%s^-  (list %s)\n%s:~  %s\n" % (ind, typ, ind, items[0])
    for it in items[1:]: s += "%s    %s\n" % (ind, it)
    return s + "%s==\n" % ind

# ------------------------------------------------------------------ x-codec
def gen_codec():
    C = V["constants"]; I = V["identity"]
    o = HEAD % ("x-codec", "dat, pass, name, base62, <data>, ids", "")
    o += "/-  *x\n/+  *test, *x-codec\n|%\n" + COMMON
    # constants
    o += """::  --- constants (vectors.json `constants`)
++  test-constants
  %%-  none
  :~  ['dom' =(%%%s dom)]
      ['kelvin' =(%s kelvin)]
      ['max-id' =(%s max-id)]
      ['max-events' =(%s max-events)]
      ['max-pass-bits' =(%s max-pass-bits)]
      ['max-dat-bits' =(104 max-dat-bits)]
      ['mat-dom' =([13 0x1e38] (mat dom))]
      ['alphabet' =(%s (rap 3 (turn (gulf 0 61) b62-chr)))]
      ['alphabet-back' =((gulf 0 61) (murn (rip 3 %s) b62-val))]
      ['not-digits' =(~ (murn (rip 3 ' /:@[`{-_+=.~') b62-val))]
  ==
""" % (C["dom"], ud(C["kelvin"]), ud(C["max_id"]), ud(C["max_events"]), ud(C["max_pass_bytes"] * 8),
       cord(C["b62_alphabet"]), cord(C["b62_alphabet"]))
    # dat
    o += "::  --- dat\n++  vec-dat\n" + lst("[id=@ud dat=@ bits=@ud]", ["[%s %s %s]" % (ud(e["id"]), ux(e["dat"]), ud(e["bits"])) for e in V["dat"]])
    o += """++  chk-dat
  |=  [id=@ud dat=@ bits=@ud]
  ^-  ?
  ?&  =(dat (make-dat 1 id))
      =(`[1 id] (parse-dat dat))
      =(bits (met 0 dat))
  ==
++  test-dat
  (none (turn vec-dat |=(v=[id=@ud dat=@ bits=@ud] [(scot %ud id.v) (chk-dat v)])))
++  test-teeth-dat
  %-  all-false
  %-  zing
  %+  turn  vec-dat
  |=  v=[id=@ud dat=@ bits=@ud]
  :~  [(cat 3 'id+1 ' (scot %ud id.v)) (chk-dat v(id +(id.v)))]
      [(cat 3 'dat^1 ' (scot %ud id.v)) (chk-dat v(dat (mix 1 dat.v)))]
      [(cat 3 'bits ' (scot %ud id.v)) (chk-dat v(bits +(bits.v)))]
  ==
"""
    o += "++  vec-dat-reject\n" + lst("[nam=@t dat=@]", ["[%s %s]" % (cord(e["name"]), ux(e["dat"])) for e in V["dat_reject"]])
    fk = V["dat_foreign_kelvin"]
    o += """++  test-dat-reject
  (none (turn vec-dat-reject |=(v=[nam=@t dat=@] [nam.v =(~ (parse-dat dat.v))])))
++  test-teeth-dat-reject
  ::  the same check on every GOOD dat must say "not rejected"
  (all-false (turn vec-dat |=(v=[id=@ud dat=@ bits=@ud] [(scot %%ud id.v) =(~ (parse-dat dat.v))])))
++  test-dat-foreign-kelvin
  ::  kelvin is returned, not judged
  ;:  weld
    (expect-eq !>(`(unit [@ud @ud])``[%s %s]) !>((parse-dat %s)))
    (expect-eq !>(`@`%s) !>((make-dat %s %s)))
  ==
""" % (ud(fk["kelvin"]), ud(fk["id"]), ux(fk["dat"]), ux(fk["dat"]), ud(fk["kelvin"]), ud(fk["id"]))
    # mat-at properties (not in vectors.json: the bounded reader against the kernel's +mat)
    o += """::  --- +mat-at against the kernel's +mat (properties, not vectors)
++  test-mat-at
  =/  vals=(list @)
    :~  0  1  2  3  7  8  255  256  %x  (bex 62)  (dec (bex 63))  (bex 63)
        (dec (bex 64))  (dec (bex 104))  (dec (bex 255))
    ==
  %-  none
  %+  weld
    %+  turn  vals
    |=  v=@
    =/  m  (mat v)
    :-  (cat 3 'round-trip ' (scot %ux v))
    ?&  =(`[p.m v] (mat-at q.m p.m 0 255))
        ::  same item at an offset, behind 5 one-bits
        =(`[p.m v] (mat-at (can 0 ~[[5 31] m]) (add 5 p.m) 5 255))
        ::  agrees with +rub wherever +rub is safe
        =([p.m v] (rub 0 q.m))
    ==
  :~  ['cap' =(~ (mat-at q:(mat (bex 63)) p:(mat (bex 63)) 0 63))]
      ['cap-ok' =(`[p:(mat (dec (bex 63))) (dec (bex 63))] (mat-at q:(mat (dec (bex 63))) p:(mat (dec (bex 63))) 0 63))]
      ['empty' =(~ (mat-at 0 0 0 8))]
      ['past-end' =(~ (mat-at 1 1 1 8))]
      ['zero-run-9' =(~ (mat-at (bex 9) 10 0 255))]
      ['zero-run-33' =(~ (mat-at (bex 33) 34 0 255))]
      ['truncated' =(~ (mat-at q:(mat 255) (dec p:(mat 255)) 0 255))]
      ['lone-1-bit' =(`[1 0] (mat-at 1 1 0 8))]
      ::  the length-of-length bound holds whatever the cap: 8 zero bits pass, 9 do not
      ['bound-8' =(`[p:(mat (bex 254)) (bex 254)] (mat-at q:(mat (bex 254)) p:(mat (bex 254)) 0 1.000))]
      ['bound-9' =(~ (mat-at q:(mat (bex 255)) p:(mat (bex 255)) 0 1.000))]
  ==
::  --- canonical form: an item whose value is padded with a zero bit is one
::      +rub and +mat-at both read, so only the re-encode checks refuse it
++  pad-mat
  |=  a=@
  ^-  [p=@ud q=@]
  =/  m  (mat (add a (bex (met 0 a))))
  [p.m (sub q.m (bex (dec p.m)))]
++  test-noncanonical
  =/  id=@ud   2.000.000.000.000.000.000
  =/  dat=@    (make-dat 1 id)
  =/  ugn=@    0x7b0e.22f9.24bf.d30e.a08c.f36a.4e26.74d4.53fe.be19.6ae3.604b.a2d8.1a5d.9f33.9931
  =/  pad-kel  (can 0 ~[(mat %x) (pad-mat 1) (mat id)])
  =/  pad-dom  (can 0 ~[(pad-mat %x) (mat 1) (mat id)])
  =/  pad-id   (can 0 ~[(mat %x) (mat 1) (pad-mat id) [1 1]])
  =/  pad-pas  (can 0 ~[[8 'c'] [256 ugn] [256 7] (pad-mat dat) [3 5]])
  =/  pd       (pad-mat dat)
  %-  none
  :~  ['pad-mat-differs' !=((mat 1) (pad-mat 1))]
      ['rub-reads-it' =([p.pd dat] (rub 0 (can 0 ~[pd [1 1]])))]
      ['mat-at-reads-it' =(`[p.pd dat] (mat-at (can 0 ~[pd [1 1]]) +(p.pd) 0 104))]
      ['good-dat' =(`[1 id] (parse-dat dat))]
      ['padded-kelvin' =(~ (parse-dat pad-kel))]
      ['padded-domain' =(~ (parse-dat pad-dom))]
      ['padded-id' =(~ (parse-dat pad-id))]
      ['good-pass' =(`[ugn 7 dat 5] (split-pass (make-pass ugn 7 dat 5)))]
      ['padded-dat-in-pass' =(~ (split-pass pad-pas))]
      ['padded-pass-differs' !=(pad-pas (make-pass ugn 7 dat 5))]
  ==
"""
    # base62
    o += "::  --- base62\n++  vec-b62\n" + lst("[val=@ len=@ud txt=@t]", ["[%s %s %s]" % (ux(e["value"]), ud(e["length"]), cord(e["text"])) for e in V["base62"]])
    o += """++  chk-b62
  |=  [val=@ len=@ud txt=@t]
  ^-  ?
  &(=(`txt (b62-encode val len)) =(`val (b62-decode txt)) =(len (met 3 txt)))
++  test-b62
  (none (turn vec-b62 |=(v=[val=@ len=@ud txt=@t] [(scot %ux val.v) (chk-b62 v)])))
++  test-teeth-b62
  %-  all-false
  %-  zing
  %+  turn  vec-b62
  |=  v=[val=@ len=@ud txt=@t]
  :~  [(cat 3 'val+1 ' (scot %ux val.v)) (chk-b62 v(val +(val.v)))]
      [(cat 3 'len-1 ' (scot %ux val.v)) (chk-b62 v(len (dec len.v)))]
      [(cat 3 'txt ' (scot %ux val.v)) (chk-b62 v(txt (cat 3 txt.v '0')))]
  ==
++  test-b62-edges
  %-  none
  :~  ['does-not-fit' =(~ (b62-encode 62 1))]
      ['fits' =(`'z' (b62-encode 61 1))]
      ['len-0' =(~ (b62-encode 1 0))]
      ['decode-empty' =(~ (b62-decode ''))]
      ['decode-97' =(~ (b62-decode (fil 3 97 '0')))]
      ['decode-96' =(`0 (b62-decode (fil 3 96 '0')))]
      ['decode-bad-char' =(~ (b62-decode 'ab-c'))]
      ['2^520-fits-88' =(`(dec (bex 520)) (bind (b62-encode (dec (bex 520)) 88) |=(t=@t (need (b62-decode t)))))]
      ['2^568-fits-96' =(`(dec (bex 568)) (bind (b62-encode (dec (bex 568)) 96) |=(t=@t (need (b62-decode t)))))]
  ==
"""
    # data
    def data(e):
        f = e["fief"]
        return "[%s %s %s]" % (ux(e["ugn"]), ux(e["cry"]), "~" if f is None else "[~ %s %s]" % (ipv4(f["ip_num"]), ud(f["port"])))
    o += "::  --- <data>\n++  vec-data\n" + lst("[nam=@t d=data txt=@t]", ["[%s %s %s]" % (cord(e["name"]), data(e), cord(e["text"])) for e in V["data"]])
    o += """++  chk-data
  |=  [nam=@t d=data txt=@t]
  ^-  ?
  ?&  =(txt (en-data d))
      =(`d (de-data txt))
      =(?~(fief.d 88 96) (met 3 txt))
  ==
++  test-data
  (none (turn vec-data |=(v=[nam=@t d=data txt=@t] [nam.v (chk-data v)])))
++  test-teeth-data
  %-  all-false
  %-  zing
  %+  turn  vec-data
  |=  v=[nam=@t d=data txt=@t]
  :~  [(cat 3 'ugn ' nam.v) (chk-data v(ugn.d (mix 1 ugn.d.v)))]
      [(cat 3 'cry ' nam.v) (chk-data v(cry.d (mix 1 cry.d.v)))]
      [(cat 3 'fief ' nam.v) (chk-data v(fief.d ?~(fief.d.v `[.1.2.3.4 1] ~)))]
  ==
"""
    o += "++  vec-data-reject\n" + lst("[nam=@t txt=@t]", ["[%s %s]" % (cord(e["name"]), cord(e["text"])) for e in V["data_reject"]])
    o += """++  test-data-reject
  (none (turn vec-data-reject |=(v=[nam=@t txt=@t] [nam.v =(~ (de-data txt.v))])))
++  test-teeth-data-reject
  (all-false (turn vec-data |=(v=[nam=@t d=data txt=@t] [nam.v =(~ (de-data txt.v))])))
"""
    # parse-id
    o += "::  --- ids\n++  vec-id\n" + lst("[txt=@t exp=(unit @ud)]", ["[%s %s]" % (cord(e["text"]), unit(None if e["expect"] is None else ud(e["expect"]))) for e in V["parse_id"]])
    o += """++  test-parse-id
  (none (turn vec-id |=(v=[txt=@t exp=(unit @ud)] [txt.v =(exp.v (parse-id txt.v))])))
++  test-teeth-parse-id
  %-  all-false
  %+  turn  vec-id
  |=  v=[txt=@t exp=(unit @ud)]
  [txt.v =(?~(exp.v `1 `+(u.exp.v)) (parse-id txt.v))]
"""
    # on-curve
    o += "::  --- signing keys and names\n++  vec-curve\n" + lst("[nam=@t ugn=@ ok=? fig=(unit @p)]",
        ["[%s %s %s %s]" % (cord(e["name"]), ux(e["ugn"]), loob(e["on_curve"]), "~" if e["fig"] is None else "[~ `@p`%s]" % ux(e["fig"])) for e in V["on_curve"]])
    o += """++  curve-dat  `@`%s
++  chk-curve
  |=  [nam=@t ugn=@ ok=? fig=(unit @p)]
  ^-  ?
  &(=(ok (on-curve ugn)) =(fig (^fig ugn curve-dat)) =(ok ?=(^ fig)))
++  test-on-curve
  (none (turn vec-curve |=(v=[nam=@t ugn=@ ok=? fig=(unit @p)] [nam.v (chk-curve v)])))
++  test-teeth-on-curve
  %%-  all-false
  %%-  zing
  %%+  turn  vec-curve
  |=  v=[nam=@t ugn=@ ok=? fig=(unit @p)]
  :~  [(cat 3 'ok ' nam.v) (chk-curve v(ok !ok.v))]
      [(cat 3 'fig ' nam.v) (chk-curve v(fig ?~(fig.v `~zod `+(u.fig.v))))]
  ==
++  test-fig-binds-dat
  ::  the same key under another root is another name
  =/  ugn=@  %s
  %%-  none
  :~  ['other-root' !=((fig ugn (make-dat 1 20)) (fig ugn curve-dat))]
      ['other-kelvin' !=((fig ugn (make-dat 2 %s)) (fig ugn curve-dat))]
      ['deterministic' =((fig ugn curve-dat) (fig ugn curve-dat))]
  ==
++  test-star-ok
  %%-  none
  :~  ['identity' (star-ok %s)]
      ['galaxy-sponsor' !(star-ok `@p`(add (lsh [3 15] 1) 255))]
      ['star-sponsor' (star-ok `@p`(add (lsh [3 15] 1) 256))]
      ['planet' !(star-ok ~sampel-palnet)]
      ['moon' !(star-ok ~doznec-sampel-palnet)]
      ['galaxy' !(star-ok ~zod)]
      ['too-big' !(star-ok `@p`(bex 128))]
  ==
++  test-fief-ok
  %%-  none
  :~  ['ok' (fief-ok .203.0.113.7 31.337 |)]
      ['private-ok' (fief-ok .10.0.0.1 1 |)]
      ['port-0' !(fief-ok .203.0.113.7 0 |)]
      ['port-65535' (fief-ok .203.0.113.7 65.535 |)]
      ['port-65536' !(fief-ok .203.0.113.7 65.536 |)]
      ['zero-net' !(fief-ok .0.1.2.3 1 |)]
      ['multicast' !(fief-ok .224.0.0.1 1 |)]
      ['223' (fief-ok .223.255.255.255 1 |)]
      ['broadcast' !(fief-ok .255.255.255.255 1 |)]
      ['loopback' !(fief-ok .127.0.0.1 1 |)]
      ['loopback-test' (fief-ok .127.0.0.1 1 &)]
      ['zero-net-test' !(fief-ok .0.1.2.3 1 &)]
      ['port-0-test' !(fief-ok .127.0.0.1 0 &)]
  ==
""" % (ux(I["dat"]), ux(I["ugn"]), ud(I["root_id"]), I["who"])
    # identity
    o += """::  --- the test identity (vectors.json `identity`), against the kernel's own cric
++  id-who      `@p`%s
++  id-ugn      `@`%s
++  id-dat      `@`%s
++  id-root     `@ud`%s
++  id-sgn      `@`%s
+$  id-life
  $:  nam=@t  tip=@ud  cry-seed=@  cry=@  ring=@  pas=@  bytes=@ud
      feed=@t  life=@ud  rift=@ud  seed-label=@t
  ==
++  vec-life
""" % (ux(I["who_hex"]), ux(I["ugn"]), ux(I["dat"]), ud(I["root_id"]), ux(I["sgn_seed"]))
    items = []
    for L, lab in (("life1", "xgw-vector-cry-1"), ("life3", "xgw-vector-cry-3")):
        d = I[L]
        items.append(":*  %s  %s\n          %s\n          %s\n          %s\n          %s\n          %s\n          %s\n          %s  %s  %s\n      ==" % (
            cord(L), ud(d["tip"]), ux(d["cry_seed"]), ux(d["cry"]), ux(d["ring"]), ux(d["pass"]), ud(d["pass_bytes"]),
            cord(d["feed"]), ud(d["feed_life"]), ud(d["feed_rift"]), cord(lab)))
    o += lst("id-life", items)
    o += """++  chk-life
  |=  v=id-life
  ^-  (list [@t ?])
  =/  n  |=(t=@t (rap 3 ~[nam.v ' ' t]))
  :~  [(n 'who-hex') =(`@`id-who `@`%s)]
      [(n 'sgn-seed') =(id-sgn (shax 'xgw-vector-sgn-0'))]
      [(n 'ugn-of-seed') =(id-ugn pub:(luck:ed:crypto id-sgn))]
      [(n 'cry-seed') =(cry-seed.v (shax seed-label.v))]
      [(n 'cry-of-seed') =(cry.v pub:(luck:ed:crypto cry-seed.v))]
      [(n 'dat') =(id-dat (make-dat 1 id-root))]
      [(n 'make-pass') =(pas.v (make-pass id-ugn cry.v id-dat tip.v))]
      [(n 'pass-bytes') =(bytes.v (met 3 pas.v))]
      [(n 'split-pass') =(`[id-ugn cry.v id-dat tip.v] (split-pass pas.v))]
      [(n 'fig') =(`id-who (fig id-ugn id-dat))]
      [(n 'star-ok') (star-ok id-who)]
      ::  SPEC 4.1: the ring is the pass layout with the seeds and 'C'
      :-  (n 'ring-layout')
      =(ring.v (can 0 ~[[8 'C'] [256 id-sgn] [256 cry-seed.v] (mat id-dat) [(met 0 tip.v) tip.v]]))
      ::  the kernel agrees: ring -> pass, pass -> name
      [(n 'kernel-nol') =(pas.v pub:ex:(nol:nu:cric:crypto ring.v))]
      [(n 'kernel-fig') =(`@`id-who `@`fig:ex:(com:nu:cric:crypto pas.v))]
      :-  (n 'feed')
      =([[%%2 ~] id-who rift.v [[life.v ring.v] ~]] (cue (slav %%uw feed.v)))
  ==
++  test-identity
  (none (zing (turn vec-life chk-life)))
++  test-teeth-identity
  ::  each corrupted field must break at least one check
  %%-  none
  %%-  zing
  %%+  turn  vec-life
  |=  v=id-life
  =/  broke  |=(w=id-life (lien (chk-life w) |=([@t ok=?] !ok)))
  :~  [(cat 3 'tip ' nam.v) (broke v(tip +(tip.v)))]
      [(cat 3 'cry-seed ' nam.v) (broke v(cry-seed (mix 1 cry-seed.v)))]
      [(cat 3 'cry ' nam.v) (broke v(cry (mix 1 cry.v)))]
      [(cat 3 'ring ' nam.v) (broke v(ring (mix (bex 300) ring.v)))]
      [(cat 3 'pas ' nam.v) (broke v(pas (mix (bex 300) pas.v)))]
      [(cat 3 'bytes ' nam.v) (broke v(bytes +(bytes.v)))]
      [(cat 3 'life ' nam.v) (broke v(life +(life.v)))]
      [(cat 3 'rift ' nam.v) (broke v(rift +(rift.v)))]
  ==
++  test-identity-data
  %%-  none
  :~  ['life1-data' =(`[id-ugn %s ~] (de-data %s))]
      ['life1-data-fief' =(`[id-ugn %s `[.203.0.113.7 31.337]] (de-data %s))]
  ==
""" % (ux(I["who_hex"]), ux(I["life1"]["cry"]), cord(I["life1"]["data"]), ux(I["life1"]["cry"]), cord(I["life1"]["data_with_fief"]))
    # split-pass hostile
    o += """::  --- +split-pass is total (SPEC 2.2); none of these may crash
++  test-split-pass-hostile
  =/  good=@  pas:(snag 0 vec-life)
  =/  sp  (need (split-pass good))
  %-  none
  :~  ['zero' =(~ (split-pass 0))]
      ['just-c' =(~ (split-pass 'c'))]
      ['wrong-suite' =(~ (split-pass (add 1 good)))]
      ['ring-not-pass' =(~ (split-pass ring:(snag 0 vec-life)))]
      ::  a 33-bit zero run at bit 520 (bails +rub and com:nu:cric)
      ['zero-run-33' =(~ (split-pass (can 0 ~[[520 good] [33 0] [1 1] [40 0xff.ffff.ffff]])))]
      ['exactly-520-bits' =(~ (split-pass (end [0 520] good)))]
      ['89-bytes' =(~ (split-pass (can 3 ~[[65 good] [24 (dec (bex 192))]])))]
      ['no-xtr' =(`[ugn.sp cry.sp dat.sp 0] (split-pass (make-pass ugn.sp cry.sp dat.sp 0)))]
      ['round-trip' =(good (make-pass sp))]
      ['dat-over-104-bits' =(~ (split-pass (make-pass ugn.sp cry.sp (bex 104) 5)))]
      ['dat-104-bits' =(`[ugn.sp cry.sp (dec (bex 104)) 5] (split-pass (make-pass ugn.sp cry.sp (dec (bex 104)) 5)))]
  ==
--
"""
    return o

# ------------------------------------------------------------------ x-post
def fbody(f):
    if "body_repeat" in f: return ("rep", f["body_repeat"]["byte"], f["body_repeat"]["count"])
    return None if f["body"] is None else f["body"].encode("utf-8")
def octs(b):
    if b is None: return "~"
    if isinstance(b, tuple): return "[~ %s (fil 3 %s %s)]" % (ud(b[2]), ud(b[2]), cord(b[1]))
    return "[~ %s %s]" % (ud(len(b)), cord(b))
def fixtures():
    out = []
    for fn in sorted(os.listdir(FIXDIR)):
        if not fn.endswith(".json"): continue
        b = open(os.path.join(FIXDIR, fn), "rb").read()
        j = json.loads(b)
        want = int(j.get("id_str", "5"))
        out.append((fn[:-5], want, b, X.read_response(want, 200, b)))
    return out

def gen_post():
    C = V["constants"]; I = V["identity"]
    o = HEAD % ("x-post", "the X endpoint, response classification, text grammar", " and vectors/fixtures/*.json")
    o += "/-  *x\n/+  *test, *x-codec, *x-post\n|%\n" + COMMON
    o += """::  --- constants
++  test-constants
  %%-  none
  :~  ['max-text' =(%s max-text)]
      ['max-body' =(%s max-body)]
      ['canary-id' =(%s canary-id)]
      ['ua' =('groundwire-x/1' ua)]
      ['real-base' =('https://cdn.syndication.twimg.com' real-base)]
  ==
++  test-url
  %%-  none
  :~  ['real' =('https://cdn.syndication.twimg.com/tweet-result?id=20&token=a' (url '' 20))]
      ['no-dots' =('https://cdn.syndication.twimg.com/tweet-result?id=2000000000000000111&token=a' (url '' 2.000.000.000.000.000.111))]
      ['mock' =('http://127.0.0.1:8787/tweet-result?id=9223372036854775807&token=a' (url 'http://127.0.0.1:8787' max-id))]
  ==
""" % (ud(C["max_text_bytes"]), ud(C["max_body_bytes"]), ud(C["canary_id"]))
    # tokens
    def toks(e):
        if e is None: return "~"
        if not e: return "[~ ~]"
        return "[~ ~[%s]]" % " ".join(cord(x) for x in e)
    o += "::  --- text grammar\n++  vec-tokens\n" + lst("[txt=@t exp=(unit (list @t))]", ["[%s %s]" % (cord(e["text"]), toks(e["expect"])) for e in V["tokens"]])
    o += """++  test-tokens
  (none (turn vec-tokens |=(v=[txt=@t exp=(unit (list @t))] [txt.v =(exp.v (tokens txt.v))])))
++  test-teeth-tokens
  %-  all-false
  %+  turn  vec-tokens
  |=  v=[txt=@t exp=(unit (list @t))]
  [txt.v =(?~(exp.v `~ `['x' u.exp.v]) (tokens txt.v))]
++  test-tokens-edges
  %-  none
  :~  ['2048-bytes' =(`~[(fil 3 2.048 'a')] (tokens (fil 3 2.048 'a')))]
      ['2049-bytes' =(~ (tokens (fil 3 2.049 'a')))]
      ['2049-spaces' =(~ (tokens (fil 3 2.049 ' ')))]
      ['del' =(~ (tokens 'a\\7fb'))]
      ['vt' =(~ (tokens 'a\\0bb'))]
      ['nul-inside' =(~ (tokens (can 3 ~[[1 'a'] [1 0] [1 'b']])))]
      ['mention-16' =(`~['a'] (tokens '@abcdefghijklmno a'))]
      ['mention-17' =(`~['@abcdefghijklmnop' 'a'] (tokens '@abcdefghijklmnop a'))]
      ['bare-at' =(`~['@' 'a'] (tokens '@ a'))]
      ['mention-dot' =(`~['@a.b' 'c'] (tokens '@a.b c'))]
      ['is-mention' &((is-mention '@a_B9') !(is-mention 'a') !(is-mention '@') !(is-mention '@a-b'))]
      ['is-nym' &((is-nym '.a') (is-nym '.a.b') !(is-nym '.') !(is-nym 'a.b') !(is-nym '.A') !(is-nym '.a1'))]
      ['nym-160' (is-nym (cat 3 '.' (fil 3 159 'a')))]
      ['nym-161' !(is-nym (cat 3 '.' (fil 3 160 'a')))]
  ==
"""
    o += "++  vec-gw\n" + lst("[txt=@t exp=?]", ["[%s %s]" % (cord(e["text"]), loob(e["expect"])) for e in V["has_groundwire"]])
    o += """++  test-has-groundwire
  (none (turn vec-gw |=(v=[txt=@t exp=?] [txt.v =(exp.v (has-groundwire txt.v))])))
++  test-teeth-has-groundwire
  (all-false (turn vec-gw |=(v=[txt=@t exp=?] [txt.v =(!exp.v (has-groundwire txt.v))])))
++  test-has-groundwire-edges
  %-  none
  :~  ['at-2048' (has-groundwire (cat 3 (fil 3 2.038 ' ') 'groundwire'))]
      ['over-2048' !(has-groundwire (cat 3 (fil 3 2.039 ' ') 'groundwire'))]
      ['empty' !(has-groundwire '')]
      ['at-2048-trailing' (has-groundwire (cat 3 'groundwire' (fil 3 2.038 10)))]
      ['over-2048-trailing' !(has-groundwire (cat 3 'groundwire' (fil 3 2.039 10)))]
      ['only-whitespace' !(has-groundwire (fil 3 10 ' '))]
  ==
::  SPEC 3.1: the root text IS the word; the old rule (contains it) must not come back
::
++  test-root-is-the-one-word
  %-  none
  :~  ['word' (has-groundwire 'groundwire')]
      ['phone-capital' (has-groundwire 'Groundwire')]
      ['upper' (has-groundwire 'GROUNDWIRE')]
      ['padded' (has-groundwire ' \\0a\\09groundwire \\0d\\0a')]
      ['gm-before' !(has-groundwire 'gm groundwire')]
      ['old-fixture-text' !(has-groundwire 'gm Groundwire')]
      ['bang' !(has-groundwire 'groundwire!')]
      ['hashtag' !(has-groundwire '#groundwire')]
      ['suffix' !(has-groundwire 'groundwired')]
      ['twice' !(has-groundwire 'groundwire groundwire')]
      ['second-line' !(has-groundwire 'groundwire\\0agm')]
      ['inner-space' !(has-groundwire 'ground wire')]
      ['vertical-tab-is-not-space' !(has-groundwire 'groundwire\\0b')]
  ==
"""
    # events
    evs = [("spawn", I["life1"]["spawn_text"]), ("rekey", I["life3"]["rekey_text"]), ("breach", I["life3"]["breach_text"])]
    items = []
    for op, txt in evs:
        pe = X.parse_event(txt); assert pe is not None and pe["op"] == op and pe["nym"] == I["nym"]
        f = pe["fief"]
        dstr = X.tokens(txt)[2]; assert txt == "%" + op + "\n\n" + pe["nym"] + "\n\n" + dstr
        items.append(":*  %s\n          %%%s  %s\n          %s\n          [%s %s %s]\n      ==" % (
            cord(txt), op, cord(pe["nym"]), cord(dstr), ux(pe["ugn"]), ux(pe["cry"]),
            "~" if f is None else "[~ %s %s]" % (ipv4(f[0]), ud(f[1]))))
    o += "++  vec-event\n" + lst("[txt=@t =op nym=@t dat=@t d=data]", items)
    o += """++  chk-event
  |=  [txt=@t =op nym=@t dat=@t d=data]
  ^-  ?
  ?&  =(txt (event-text op nym dat))
      =(`[op nym d] (parse-event txt))
      =(dat (en-data d))
  ==
++  test-event
  (none (turn vec-event |=(v=[txt=@t =op nym=@t dat=@t d=data] [`@t`op.v (chk-event v)])))
++  test-teeth-event
  %%-  all-false
  %%-  zing
  %%+  turn  vec-event
  |=  v=[txt=@t =op nym=@t dat=@t d=data]
  :~  [(cat 3 'op ' op.v) (chk-event v(op ?:(=(%%rekey op.v) %%spawn %%rekey)))]
      [(cat 3 'nym ' op.v) (chk-event v(nym (cat 3 nym.v 's')))]
      [(cat 3 'cry ' op.v) (chk-event v(cry.d (mix 1 cry.d.v)))]
      [(cat 3 'txt ' op.v) (chk-event v(txt (cat 3 txt.v ' ')))]
  ==
++  test-event-lengths
  ::  SPEC 3.3: 195 characters for the test identity's %%spawn
  (expect-eq !>(%s) !>((met 3 txt:(snag 0 vec-event))))
::  SPEC 3.3: tooling emits one blank line between the three lines; the
::  single-newline layout (and any other whitespace run) is the same event
::
++  test-event-layouts
  %%-  none
  %%-  zing
  %%+  turn  vec-event
  |=  v=[txt=@t =op nym=@t dat=@t d=data]
  =/  want  `(unit event)`[~ op.v nym.v d.v]
  =/  blank   (rap 3 ~['%%' op.v 10 10 nym.v 10 10 dat.v])
  =/  single  (rap 3 ~['%%' op.v 10 nym.v 10 dat.v])
  :~  [(cat 3 'emits-blank-lines ' op.v) &(=(blank txt.v) =(blank (event-text op.v nym.v dat.v)))]
      [(cat 3 'blank ' op.v) =(want (parse-event blank))]
      [(cat 3 'single ' op.v) =(want (parse-event single))]
      [(cat 3 'same ' op.v) &(?=(^ (parse-event single)) =((parse-event single) (parse-event blank)))]
      [(cat 3 'not-single ' op.v) !=(single (event-text op.v nym.v dat.v))]
      [(cat 3 'crlf ' op.v) =(want (parse-event (rap 3 ~['%%' op.v 13 10 13 10 nym.v 13 10 13 10 dat.v])))]
      [(cat 3 'three-blank ' op.v) =(want (parse-event (rap 3 ~['%%' op.v 10 10 10 nym.v 10 10 10 dat.v 10])))]
      [(cat 3 'tokens-same ' op.v) =((tokens single) (tokens blank))]
      [(cat 3 'fits-280 ' op.v) (lte (met 3 txt.v) 280)]
  ==
::  the longest text tooling can emit: 7 + 2 + 156 + 2 + 96 = 263
::
++  test-event-longest
  =/  e    (snag 2 vec-event)
  =/  nym  (cat 3 '.' (fil 3 155 'a'))
  =/  dat  (en-data [ugn.d.e cry.d.e `[.203.0.113.7 31.337]])
  ;:  weld
    (expect-eq !>(263) !>((met 3 (event-text %%breach nym dat))))
    (expect-eq !>(96) !>((met 3 dat)))
    (expect-eq !>(`(unit event)`[~ %%breach nym [ugn.d.e cry.d.e `[.203.0.113.7 31.337]]]) !>((parse-event (event-text %%breach nym dat))))
  ==
++  test-event-refused
  =/  e    (snag 0 vec-event)
  =/  bad  |=(t=@t =(~ (parse-event t)))
  %%-  none
  :~  ['good' !(bad txt.e)]
      ['spaces-ok' !(bad (rap 3 ~['%%spawn ' nym.e '  ' dat.e ' ']))]
      ['mention-ok' !(bad (rap 3 ~['@alice @bob ' txt.e]))]
      ['empty' (bad '')]
      ['two-tokens' (bad (rap 3 ~['%%spawn ' nym.e]))]
      ['four-tokens' (bad (rap 3 ~[txt.e ' x']))]
      ['op-no-cen' (bad (rap 3 ~['spawn ' nym.e ' ' dat.e]))]
      ['op-case' (bad (rap 3 ~['%%Spawn ' nym.e ' ' dat.e]))]
      ['op-unknown' (bad (rap 3 ~['%%fief ' nym.e ' ' dat.e]))]
      ['nym-no-dot' (bad (rap 3 ~['%%spawn ' (rsh [3 1] nym.e) ' ' dat.e]))]
      ['nym-upper' (bad (rap 3 ~['%%spawn .Resides ' dat.e]))]
      ['data-short' (bad (rap 3 ~['%%spawn ' nym.e ' ' (rsh [3 1] dat.e)]))]
      ['amp' (bad (rap 3 ~[txt.e ' &amp;']))]
      ['link' (bad (rap 3 ~[txt.e ' https://t.co/abc']))]
      ['mention-after' (bad (rap 3 ~[txt.e ' @bob']))]
      ['non-ascii' (bad (rap 3 ~[txt.e ' \\c3\\a9']))]
  ==
""" % ud(I["life1"]["spawn_text_len"])
    # fetch
    items = []
    for f in V["fetch"]:
        if f["status"] is None: continue
        k, v = f["expect"]
        items.append(":*  %s  %s  %s\n          %s\n          %s\n      ==" % (
            cord(f["name"]), ud(f["want"]), ud(f["status"]), octs(fbody(f)),
            fetched(k, f["expect_post"] if k == "post" else v)))
    nfetch = len(items)
    o += "::  --- response classification (vectors.json `fetch`; body ~ = the response had no body)\n"
    o += "+$  fetch-vec  [nam=@t want=@ud sas=@ud body=(unit octs) exp=fetched]\n++  vec-fetch\n" + lst("fetch-vec", items)
    o += """++  chk-fetch
  |=  v=fetch-vec
  ^-  ?
  =(exp.v (read-body want.v sas.v body.v))
++  test-fetch
  (none (turn vec-fetch |=(v=fetch-vec [nam.v (chk-fetch v)])))
++  test-fetch-count
  (expect-eq !>(%s) !>((lent vec-fetch)))
++  test-fetch-body-lengths
  ::  the generator's byte counts are the real ones (no vector here has a trailing NUL)
  %%-  none
  %%+  turn  vec-fetch
  |=  v=fetch-vec
  [nam.v ?~(body.v & =(p.u.body.v (met 3 q.u.body.v)))]
++  test-teeth-fetch
  ::  every vector: a different expectation fails; every %%post: each field is compared
  %%-  all-false
  %%-  zing
  %%+  turn  vec-fetch
  |=  v=fetch-vec
  ^-  (list [@t ?])
  =/  n  |=(t=@t (rap 3 ~[nam.v ' ' t]))
  ?.  ?=(%%post -.exp.v)
    :~  [(n 'tag') (chk-fetch v(exp [%%junk %%teeth]))]
        [(n 'class') (chk-fetch v(exp ?:(?=(%%junk -.exp.v) [%%retry why.exp.v] [%%junk why.exp.v])))]
    ==
  =/  p  post.exp.v
  :~  [(n 'id') (chk-fetch v(exp [%%post p(id +(id.p))]))]
      [(n 'author') (chk-fetch v(exp [%%post p(author +(author.p))]))]
      [(n 'handle') (chk-fetch v(exp [%%post p(handle (cat 3 handle.p 'x'))]))]
      [(n 'name') (chk-fetch v(exp [%%post p(name (cat 3 name.p 'x'))]))]
      [(n 'text') (chk-fetch v(exp [%%post p(text (cat 3 text.p 'x'))]))]
      [(n 'parent') (chk-fetch v(exp [%%post p(parent ?~(parent.p `1 ~))]))]
      [(n 'edited') (chk-fetch v(exp [%%post p(edited !edited.p)]))]
      [(n 'replies') (chk-fetch v(exp [%%post p(replies +(replies.p))]))]
      [(n 'until') (chk-fetch v(exp [%%post p(until +(until.p))]))]
      [(n 'created') (chk-fetch v(exp [%%post p(created (cat 3 created.p 'x'))]))]
      [(n 'want') (chk-fetch v(want +(want.v)))]
      [(n 'status') (chk-fetch v(sas 500))]
  ==
++  test-fetch-tags
  ::  the vectors produce every tag of CONTRACT 3.3
  =/  got=(set [@tas @tas])
    %%-  silt
    %%+  turn  vec-fetch
    |=  v=fetch-vec
    =/  r  (read-body want.v sas.v body.v)
    ?:(?=(%%post -.r) [%%post %%post] [-.r why.r])
  =/  want=(list [@tas @tas])
    :~  [%%post %%post]  [%%gone %%not-found]  [%%gone %%tombstone]
        [%%retry %%transport]  [%%retry %%status-429]  [%%retry %%status-5xx]  [%%retry %%status]
        [%%junk %%empty-body]  [%%junk %%too-large]  [%%junk %%not-json]  [%%junk %%not-object]
        [%%junk %%empty-object]  [%%junk %%no-typename]  [%%junk %%typename]  [%%junk %%id]
        [%%junk %%wrong-id]  [%%junk %%user-id]  [%%junk %%text]  [%%junk %%parent]
        [%%junk %%edit-fields]
    ==
  ;:  weld
    (expect-eq !>(`(list [@tas @tas])`~) !>((skip want |=(t=[@tas @tas] (~(has in got) t)))))
    (expect-eq !>((lent want)) !>(~(wyt in got)))
  ==
++  test-reply-count-is-information
  ::  SPEC 5.2: conversation_count is optional.  missing, mistyped or over-long
  ::  it is 0 and the post is still a %%post: no rule reads the count
  =/  odd=(list @t)
    :~  'no-conversation-count'  'conversation-count-string'  'conversation-count-float'
        'conversation-count-negative-zero'  'conversation-count-11-digits'
    ==
  =/  hit  (skim vec-fetch |=(v=fetch-vec (lien odd |=(n=@t =(n nam.v)))))
  ;:  weld
    (expect-eq !>((lent odd)) !>((lent hit)))
    %%-  none
    %%+  turn  hit
    |=  v=fetch-vec
    =/  r  (read-body want.v sas.v body.v)
    [nam.v &(?=(%%post -.r) ?=(%%post -.exp.v) =(0 replies.post.r))]
  ==
++  test-read-body-edges
  ::  not in vectors.json: octs whose length and atom disagree, and status precedence
  %%-  none
  :~  ['nul-padded' =([%%junk %%not-json] (read-body 5 200 `[3 '{}']))]
      ['length-short' =([%%junk %%not-json] (read-body 5 200 `[1 '{}']))]
      ['all-nul' =([%%junk %%not-json] (read-body 5 200 `[4 0]))]
      ['exactly-max' =([%%junk %%not-json] (read-body 5 200 `[65.536 (fil 3 65.536 'a')]))]
      ['404-first' =([%%gone %%not-found] (read-body 5 404 ~))]
      ['504-big-len-zero-atom' =([%%retry %%status-5xx] (read-body 5 504 `[1 0]))]
      ['status-0' =([%%retry %%status] (read-body 5 0 ~))]
      ['status-201' =([%%retry %%status] (read-body 5 201 `[2 '{}']))]
      ['never-retry-from-post-of' =([%%junk %%not-object] (post-of 5 [%%a ~]))]
      ['post-of-null' =([%%junk %%not-object] (post-of 5 ~))]
  ==
++  test-read-response
  ::  the transport half (vectors.json `fetch` entry with status null, and SPEC 5.2)
  %%-  none
  :~  ['progress' =(~ (read-response 5 [%%progress [200 ~] 0 ~ ~]))]
      ['progress-with-bytes' =(~ (read-response 5 [%%progress [200 ~] 10 `20 `[2 '{}']]))]
      ['cancel' =(`[%%retry %%transport] (read-response 5 [%%cancel ~]))]
      ['504-no-file' =(`[%%retry %%transport] (read-response 5 [%%finished [504 ~] ~]))]
      ['504-file' =(`[%%retry %%status-5xx] (read-response 5 [%%finished [504 ~] `['text/html' [2 'no']]]))]
      ['404' =(`[%%gone %%not-found] (read-response 5 [%%finished [404 ~] ~]))]
      ['200-no-file' =(`[%%junk %%empty-body] (read-response 5 [%%finished [200 ~] ~]))]
      ['200-empty-object' =(`[%%junk %%empty-object] (read-response 5 [%%finished [200 ~] `['application/json' [2 '{}']]]))]
      :-  'finished-is-read-body'
      %%+  levy  vec-fetch
      |=  v=fetch-vec
      .=  `exp.v
      %%+  read-response  want.v
      [%%finished [sas.v ~] ?~(body.v ~ `['application/json' u.body.v])]
  ==
""" % ud(nfetch)
    # fixtures
    items = []
    for name, want, b, (k, v) in fixtures():
        items.append(":*  %s  %s\n          %s\n          %s\n      ==" % (cord(name), ud(want), "[%s %s]" % (ud(len(b)), cord(b)), fetched(k, v)))
    o += "::  --- the mock X posts (vectors/fixtures/*.json, byte for byte; expectations from the Python twin)\n"
    o += "++  vec-fixture\n" + lst("[nam=@t want=@ud body=octs exp=fetched]", items)
    o += """++  test-fixtures
  %-  none
  %+  turn  vec-fixture
  |=  v=[nam=@t want=@ud body=octs exp=fetched]
  [nam.v &(=(exp.v (read-body want.v 200 `body.v)) =(p.body.v (met 3 q.body.v)))]
++  test-teeth-fixtures
  %-  all-false
  %+  turn  vec-fixture
  |=  v=[nam=@t want=@ud body=octs exp=fetched]
  :-  nam.v
  ?:  ?=(%post -.exp.v)
    =(exp.v (read-body +(want.v) 200 `body.v))
  =(exp.v (read-body want.v 404 `body.v))
++  test-fixture-facts
  ::  CONTRACT 6.1, stated independently of the generated expectations
  =/  f
    |=  n=@t
    ^-  fetched
    =/  l  (skim vec-fixture |=(v=[nam=@t want=@ud body=octs exp=fetched] =(n nam.v)))
    ?~  l  [%junk %no-such-fixture]
    (read-body want.i.l 200 `body.i.l)
  =/  po  |=(n=@t =/(r (f n) ?>(?=(%post -.r) post.r)))
  %-  none
  :~  ['root' =([2.000.000.000.000.000.000 42 ~ | 1] [id author parent edited replies]:(po 'root'))]
      ['root-text' =('groundwire' text:(po 'root'))]
      ['root-groundwire' (has-groundwire text:(po 'root'))]
      ['spawn' =([2.000.000.000.000.000.111 42 `2.000.000.000.000.000.000 | 0] [id author parent edited replies]:(po 'spawn'))]
      ['spawn-event' ?=([~ %spawn *] (parse-event text:(po 'spawn')))]
      ['spawn-replied' =((po 'spawn-replied') =+((po 'spawn') -(replies 1)))]
      ['spawn-early' =([2.000.000.000.000.000.055 42 `2.000.000.000.000.000.000 | 0] [id author parent edited replies]:(po 'spawn-early'))]
      :-  'spawn-early-event'
      =/  a  (parse-event text:(po 'spawn'))
      =/  b  (parse-event text:(po 'spawn-early'))
      ?&  ?=([~ %spawn *] a)
          ?=([~ %spawn *] b)
          =(nym.u.a nym.u.b)
          =(ugn.data.u.a ugn.data.u.b)
          !=(cry.data.u.a cry.data.u.b)
      ==
      ['rekey' =([2.000.000.000.000.000.222 42 `2.000.000.000.000.000.111 | 1] [id author parent edited replies]:(po 'rekey'))]
      ['rekey-event' =(``[.203.0.113.7 31.337] (bind (parse-event text:(po 'rekey')) |=(e=event fief.data.e)))]
      ['breach' =([2.000.000.000.000.000.333 42 `2.000.000.000.000.000.222 | 0] [id author parent edited replies]:(po 'breach'))]
      ['breach-event' ?=([~ %breach *] (parse-event text:(po 'breach')))]
      ['tombstone' =([%gone %tombstone] (f 'tombstone'))]
      ['foreign' =([2.000.000.000.000.000.444 43 `2.000.000.000.000.000.000] [id author parent]:(po 'foreign'))]
      ['foreign-text' =(text:(po 'spawn') text:(po 'foreign'))]
      ['edited' =([2.000.000.000.000.000.111 &] [id edited]:(po 'edited'))]
      ['canary' =([20 12 ~ |] [id author parent edited]:(po 'canary'))]
  ==
--
"""
    return o

# ------------------------------------------------------------------ x-verify
ALL_FLAWS = ["count", "pass", "dat", "kelvin", "name", "xtr", "nym", "event-id", "author", "edited", "link",
             "no-event", "root-text", "root-id", "text", "ugn", "cry", "fief", "order", "op"]
def gen_verify():
    I = V["identity"]
    o = HEAD % ("x-verify", "the chain walk and the fork rule (SPEC 6.1 A4, 6.2, 7.1)", " and vectors/fixtures/*.json")
    o += "/-  *x\n/+  *test, mnemonyms, *x-codec, *x-post, *x-verify\n/*  words  %txt  /fil/wordlists/english/txt\n|%\n" + COMMON
    o += """::  the nym gate the agent injects (CONTRACT 3.4)
++  nym-of
  |=  w=@p
  ^-  (unit @t)
  (mole |.((de:ship:~(. me:mnemonyms [.y 128 words]) w)))
"""
    # dedupe posts
    idx = {}; arms = []
    def pref(q):
        k = json.dumps(q, sort_keys=True)
        if k not in idx:
            idx[k] = "q%d" % len(idx)
            arms.append("++  %s  `post`%s\n" % (idx[k], post(q)))
        return idx[k]
    items = []; ccl = []; nflaw = set()
    for s in V["walk"]:
        cla = "~" if s["claim"] is None else "[~ %s %s]" % (s["claim"]["who"], ux(s["claim"]["pass"]))
        refs = [pref(q) for q in s["posts_tip_first"]]
        pl = "~" if not refs else "~[%s]" % " ".join(refs)
        e = s["expect"]
        if e["result"] == "flaw":
            ex = "[%%| %%%s]" % e["value"]; nflaw.add(e["value"])
        elif e["result"] == "need": ex = "[%%& %%| %s]" % ud(e["value"])
        else:
            f = e["fief"]
            pon = "[%s %s (my [%s [2 %s]] ~) %s %s]" % (ud(e["rift"]), ud(e["life"]), ud(e["life"]), ux(e["pass"]), unit(e["sponsor"]),
                  "~" if f is None else "[~ %%if %s %s]" % (ipv4(f["ip"]), ud(f["port"])))
            prf = ":*  %s\n              %s\n              %s\n              %s\n              %s  %s  %s\n              %s  %s\n              `(list @ud)`~[%s]\n              %s  %s  %s\n          ==" % (
                  e["who"], ux(e["pass"]), cord(e["nym"]), pon, ud(e["author"]), cord(e["handle"]), cord(e["name"]),
                  ud(e["root"]), ud(e["tip"]), " ".join(ud(c) for c in e["chain"]), ud(e["replies"]), ud(e["until"]),
                  cord(e["created"]))
            ex = ":+  %%&  %%&\n          ^-  proof\n          %s" % prf
        note = ("  ::  " + s["note"]) if s.get("note") else ""
        items.append("::%s\n      :*  %s  %s  %s\n          `(list post)`%s\n          %s\n      ==" % (
            note[4:] if note else "", cord(s["name"]), cla, loob(s["test_mode"]), pl, ex))
        # what +check-claim alone must say for this scenario's claim (from the Python twin)
        if s["claim"] is not None:
            r = X.check_claim((int(s["claim"]["who_hex"], 16), int(s["claim"]["pass"], 16)), lambda w: "x")
            ccl.append("[%s [%s %s] %s]" % (cord(s["name"]), s["claim"]["who"], ux(s["claim"]["pass"]),
                       "[~ %%%s]" % r[1] if r[0] == "flaw" else "~"))
    assert nflaw == set(ALL_FLAWS), sorted(set(ALL_FLAWS) ^ nflaw)
    o += "::  --- the %d distinct posts the scenarios are built from\n" % len(arms) + "".join(arms)
    o += "::  --- vectors.json `walk`: %d scenarios\n" % len(items)
    o += "+$  walk-vec  [nam=@t cla=(unit claim) test=? pos=(list post) exp=(each (each proof @ud) flaw)]\n"
    # items start with a comment line: emit by hand
    o += "++  vec-walk\n  ^-  (list walk-vec)\n  :~\n"
    for it in items:
        c, rest = it.split("\n", 1)
        if c.strip() != "::": o += "      " + c + "\n"
        o += rest + "\n"
    o += "  ==\n"
    o += """++  chk-walk
  |=  v=walk-vec
  ^-  ?
  =(exp.v (walk cla.v pos.v nym-of test.v))
++  test-walk
  (none (turn vec-walk |=(v=walk-vec [nam.v (chk-walk v)])))
++  test-walk-count
  (expect-eq !>(%s) !>((lent vec-walk)))
++  test-walk-all-flaws
  ::  the scenarios produce every one of the 20 flaw tags
  =/  got=(set flaw)
    %%-  silt
    %%+  murn  vec-walk
    |=  v=walk-vec
    =/  r  (walk cla.v pos.v nym-of test.v)
    ?:(?=(%%| -.r) `p.r ~)
  =/  want=(list flaw)
    :~  %s
    ==
  ;:  weld
    (expect-eq !>(`(list flaw)`~) !>((skip want |=(f=flaw (~(has in got) f)))))
    (expect-eq !>(20) !>(~(wyt in got)))
  ==
++  test-teeth-walk
  ::  every scenario: a different expectation, the other test mode's result where it
  ::  matters, and for a proof each field
  %%-  all-false
  %%-  zing
  %%+  turn  vec-walk
  |=  v=walk-vec
  ^-  (list [@t ?])
  =/  n  |=(t=@t (rap 3 ~[nam.v ' ' t]))
  ?:  ?=(%%| -.exp.v)
    :~  [(n 'tag') (chk-walk v(exp [%%| ?:(?=(%%count p.exp.v) %%op %%count)]))]
        [(n 'need') (chk-walk v(exp [%%& %%| 1]))]
    ==
  ?:  ?=(%%| -.p.exp.v)
    :~  [(n 'id') (chk-walk v(exp [%%& %%| +(p.p.exp.v)]))]
        [(n 'flaw') (chk-walk v(exp [%%| %%count]))]
    ==
  =/  p=proof  p.p.exp.v
  =/  w  |=(q=proof (chk-walk v(exp [%%& %%& q])))
  :~  [(n 'who') (w p(who +(who.p)))]
      [(n 'pas') (w p(pas (mix 1 pas.p)))]
      [(n 'nym') (w p(nym (cat 3 nym.p 's')))]
      [(n 'rift') (w p(rift.point +(rift.point.p)))]
      [(n 'life') (w p(life.point +(life.point.p)))]
      [(n 'keys') (w p(keys.point ~))]
      [(n 'sponsor') (w p(sponsor.point ?~(sponsor.point.p `~zod ~)))]
      [(n 'fief') (w p(fief.point ?~(fief.point.p `[%%if .1.2.3.4 1] ~)))]
      [(n 'author') (w p(author +(author.p)))]
      [(n 'handle') (w p(handle (cat 3 handle.p 'x')))]
      [(n 'name') (w p(name (cat 3 name.p 'x')))]
      [(n 'root') (w p(root +(root.p)))]
      [(n 'tip') (w p(tip +(tip.p)))]
      [(n 'chain') (w p(chain [1 chain.p]))]
      [(n 'replies') (w p(replies +(replies.p)))]
      [(n 'until') (w p(until +(until.p)))]
      [(n 'created') (w p(created (cat 3 created.p 'x')))]
      [(n 'flaw') (chk-walk v(exp [%%| %%count]))]
  ==
++  test-teeth-walk-inputs
  ::  corrupt the INPUT of every scenario that ends in a proof: the walk must notice
  %%-  all-false
  %%-  zing
  %%+  turn  vec-walk
  |=  v=walk-vec
  ^-  (list [@t ?])
  ?.  ?=([%%& %%& *] exp.v)  ~
  ?~  pos.v  ~
  =/  n  |=(t=@t (rap 3 ~[nam.v ' ' t]))
  =/  tip=post  i.pos.v
  :~  [(n 'tip-edited') (chk-walk v(pos [tip(edited &) t.pos.v]))]
      [(n 'tip-author') (chk-walk v(pos [tip(author +(author.tip)) t.pos.v]))]
      [(n 'tip-id') (chk-walk v(pos [tip(id +(id.tip)) t.pos.v]))]
      [(n 'tip-text') (chk-walk v(pos [tip(text (cat 3 text.tip ' x')) t.pos.v]))]
      [(n 'tip-replies') (chk-walk v(pos [tip(replies +(replies.tip)) t.pos.v]))]
      [(n 'drop-root') (chk-walk v(pos (snip `(list post)`pos.v)))]
      [(n 'no-nym') =(exp.v (walk cla.v pos.v |=(@p ~) test.v))]
  ==
++  test-walk-ignores-reply-counts
  ::  anyone can reply to any post on X.  whatever the reply counts of the posts
  ::  are, every scenario ends the same way; only the proof's own count (which
  ::  is information) differs
  %%-  none
  %%+  turn  vec-walk
  |=  v=walk-vec
  ^-  [@t ?]
  :-  nam.v
  =/  pos=(list post)  (turn pos.v |=(q=post q(replies 4.242)))
  =/  r  (walk cla.v pos nym-of test.v)
  ?:  ?=(%%| -.exp.v)  =(exp.v r)
  ?:  ?=(%%| -.p.exp.v)  =(exp.v r)
  ?:  ?=(%%| -.r)  |
  ?:  ?=(%%| -.p.r)  |
  =/  a=proof  p.p.exp.v
  =/  b=proof  p.p.r
  &(=(4.242 replies.b) =(a b(replies replies.a)))
++  test-walk-proof-invariants
  ::  SPEC 6.4 on every proof the scenarios yield
  %%-  none
  %%+  murn  vec-walk
  |=  v=walk-vec
  ^-  (unit [@t ?])
  =/  r  (walk cla.v pos.v nym-of test.v)
  ?.  ?=([%%& %%& *] r)  ~
  =/  p=proof  p.p.r
  :+  ~  nam.v
  ?&  =(1 ~(wyt by keys.point.p))
      =(`[2 pas.p] (~(get by keys.point.p) life.point.p))
      =(life.point.p (lent chain.p))
      (lte rift.point.p life.point.p)
      =(?=(^ fief.point.p) ?=(^ sponsor.point.p))
      |(?=(~ sponsor.point.p) =(`who.p sponsor.point.p))
      ?=(?(~ [~ %%if *]) fief.point.p)
      =(`nym.p (nym-of who.p))
      (star-ok who.p)
      =(`tip.p (bind (split-pass pas.p) |=([@ @ @ xtr=@] xtr)))
      =(`[1 root.p] (biff (split-pass pas.p) |=([@ @ dat=@ @] (parse-dat dat))))
      ?~(cla.v & =(u.cla.v [who.p pas.p]))
  ==
++  test-walk-prefixes
  ::  the caller feeds the walk one post at a time: every proper prefix of a
  ::  complete valid chain asks for exactly the next post's id
  %%-  none
  %%-  zing
  %%+  turn  vec-walk
  |=  v=walk-vec
  ^-  (list [@t ?])
  ?.  ?=([%%& %%& *] exp.v)  ~
  =/  n=@ud  1
  |-  ^-  (list [@t ?])
  ?:  (gte n (lent pos.v))  ~
  :_  $(n +(n))
  :-  (rap 3 ~[nam.v ' prefix ' (scot %%ud n)])
  =([%%& %%| id:(snag n pos.v)] (walk cla.v (scag n pos.v) nym-of test.v))
""" % (ud(len(items)), "  ".join("%" + f for f in ALL_FLAWS))
    # check-claim
    o += "::  --- +check-claim alone, on every scenario that has a claim (~ = the claim is good)\n"
    o += "++  vec-claim\n" + lst("[nam=@t cla=claim exp=(unit flaw)]", ccl)
    o += """++  chk-claim
  |=  [nam=@t cla=claim exp=(unit flaw)]
  ^-  ?
  =/  r  (check-claim cla nym-of)
  ?-  -.r
    %%|  =(exp `p.r)
    %%&  &(?=(~ exp) =(`[ugn.p.r cry.p.r dat.p.r tip.p.r] (split-pass pas.cla)) =(`nym.p.r (nym-of who.cla)))
  ==
++  test-check-claim
  (none (turn vec-claim |=(v=[nam=@t cla=claim exp=(unit flaw)] [nam.v (chk-claim v)])))
++  test-teeth-check-claim
  %%-  all-false
  %%+  turn  vec-claim
  |=  v=[nam=@t cla=claim exp=(unit flaw)]
  [nam.v (chk-claim v(exp ?~(exp.v `%%pass ?:(?=(%%pass u.exp.v) `%%dat `%%pass))))]
++  id-who   `@p`%s
++  id-nym   `@t`%s
++  id-pas1  `@`%s
++  id-pas3  `@`%s
++  id-pas0  `@`%s
++  test-check-claim-identity
  =/  k1=known  [%s %s %s %s %s id-nym]
  %%-  none
  :~  ['nym' =(`id-nym (nym-of id-who))]
      ['life1' =([%%& k1] (check-claim [id-who id-pas1] nym-of))]
      ['life3' =([%%& k1(cry %s, tip %s)] (check-claim [id-who id-pas3] nym-of))]
      ['fork' =([%%& k1(cry %s, tip %s)] (check-claim [id-who id-pas0] nym-of))]
      ['nym-gate-fails' =([%%| %%nym] (check-claim [id-who id-pas1] |=(@p ~)))]
      ['other-who' =([%%| %%name] (check-claim [`@p`+(id-who) id-pas1] nym-of))]
      ['not-a-comet' =([%%| %%name] (check-claim [~sampel-palnet id-pas1] nym-of))]
      ['pass-0' =([%%| %%pass] (check-claim [id-who 0] nym-of))]
      ::  the order of A4: a bad pass wins over a bad name
      ['order' =([%%| %%pass] (check-claim [~zod 0] nym-of))]
  ==
""" % (ux(I["who_hex"]), cord(I["nym"]), ux(I["life1"]["pass"]), ux(I["life3"]["pass"]), ux(I["fork"]["pass"]),
       ux(I["ugn"]), ux(I["life1"]["cry"]), ux(I["dat"]), ud(I["root_id"]), ud(I["life1"]["tip"]),
       ux(I["life3"]["cry"]), ud(I["life3"]["tip"]), ux(I["fork"]["cry"]), ud(I["fork"]["tip"]))
    # points
    def point(p):
        (lf, k), = p["keys"].items()
        f = p["fief"]
        return "[%s %s (my [%s [%s %s]] ~) %s %s]" % (ud(p["rift"]), ud(p["life"]), ud(lf), ud(k["crypto_suite"]), ux(k["pass"]),
            unit(p["sponsor"]), "~" if f is None else "[~ %%if .%s %s]" % (f["if"], ud(f["port"])))
    o += """::  --- vectors.json `identity.point_life1` / `point_life3` / `point_fork` (SPEC 6.4)
++  point-of
  |=  n=@t
  ^-  (unit point)
  =/  l  (skim vec-walk |=(v=walk-vec =(n nam.v)))
  ?~  l  ~
  =/  r  (walk cla.i.l pos.i.l nym-of test.i.l)
  ?.  ?=([%%& %%& *] r)  ~
  `point.p.p.r
++  test-points
  =/  p1=point  %s
  =/  p3=point  %s
  =/  p0=point  %s
  ;:  weld
    (expect-eq !>(`p0) !>((point-of 'fork-early-claim-ok')))
    (expect-eq !>(`p0) !>((point-of 'fork-early-manual-ok')))
    (expect-eq !>(`@`id-pas0) !>(pass:(~(got by keys.p0) 1)))
    (expect-eq !>(`p1) !>((point-of 'life1-claim-ok')))
    (expect-eq !>(`p1) !>((point-of 'life1-manual-ok')))
    (expect-eq !>(`p3) !>((point-of 'life3-claim-ok')))
    (expect-eq !>(`p3) !>((point-of 'life3-manual-ok')))
    (expect-eq !>(`@`id-pas1) !>(pass:(~(got by keys.p1) 1)))
    (expect-eq !>(`@`id-pas3) !>(pass:(~(got by keys.p3) 3)))
  ==
""" % (point(I["point_life1"]), point(I["point_life3"]), point(I["point_fork"]))
    # the fork rule
    fk = []
    def idl(l): return "~" if not l else "~[%s]" % " ".join(ud(i) for i in l)
    for f in V["fork"]:
        fk.append("[%s `(list @ud)`%s `(list @ud)`%s %%%s]" % (cord(f["name"]), idl(f["pin"]), idl(f["shown"]), f["expect"]))
    o += "::  --- the fork rule (SPEC 7.1; vectors.json `fork`): how a shown chain stands to the pinned one\n"
    o += "+$  fork-vec  [nam=@t pin=(list @ud) new=(list @ud) exp=relation]\n++  vec-fork\n" + lst("fork-vec", fk)
    o += """++  chk-fork
  |=  v=fork-vec
  ^-  ?
  =(exp.v (relate pin.v new.v))
++  test-fork
  (none (turn vec-fork |=(v=fork-vec [nam.v (chk-fork v)])))
++  test-fork-count
  (expect-eq !>(%s) !>((lent vec-fork)))
++  test-fork-all-relations
  ::  the vectors produce every one of the five relations
  =/  got=(set relation)  (silt (turn vec-fork |=(v=fork-vec (relate pin.v new.v))))
  (expect-eq !>(5) !>(~(wyt in got)))
++  test-teeth-fork
  ::  every vector: each of the four other relations is refused
  %%-  all-false
  %%-  zing
  %%+  turn  vec-fork
  |=  v=fork-vec
  ^-  (list [@t ?])
  %%+  murn  `(list relation)`~[%%same %%ahead %%behind %%win %%lose]
  |=  r=relation
  ^-  (unit [@t ?])
  ?:  =(r exp.v)  ~
  `[(rap 3 ~[nam.v ' ' r]) (chk-fork v(exp r))]
++  test-fork-mirror
  ::  seen from the other side every relation is its mirror image, and a chain
  ::  is %%same as itself
  =/  flip
    |=  r=relation
    ^-  relation
    ?-  r
      %%same    %%same
      %%ahead   %%behind
      %%behind  %%ahead
      %%win     %%lose
      %%lose    %%win
    ==
  %%-  none
  %%-  zing
  %%+  turn  vec-fork
  |=  v=fork-vec
  ^-  (list [@t ?])
  :~  [(rap 3 ~[nam.v ' mirror']) =((flip exp.v) (relate new.v pin.v))]
      [(rap 3 ~[nam.v ' pin-self']) =(%%same (relate pin.v pin.v))]
      [(rap 3 ~[nam.v ' new-self']) =(%%same (relate new.v new.v))]
  ==
++  test-fork-the-lower-id-wins
  ::  stated independently of the vectors: at the first difference the lower
  ::  id wins, whatever comes after it and however long either chain is
  =/  tails=(list (list @ud))  ~[~ ~[900] ~[1 2 3] ~[999.999 1]]
  %%-  none
  %%-  zing
  %%+  turn  tails
  |=  x=(list @ud)
  ^-  (list [@t ?])
  %%-  zing
  %%+  turn  tails
  |=  y=(list @ud)
  ^-  (list [@t ?])
  :~  ['at-1-win' =(%%win (relate [200 x] [100 y]))]
      ['at-1-lose' =(%%lose (relate [100 x] [200 y]))]
      ['at-2-win' =(%%win (relate [50 200 x] [50 100 y]))]
      ['at-2-lose' =(%%lose (relate [50 100 x] [50 200 y]))]
      ['at-3-win' =(%%win (relate [50 60 200 x] [50 60 100 y]))]
      ['at-3-lose' =(%%lose (relate [50 60 100 x] [50 60 200 y]))]
  ==
""" % ud(len(fk))
    # fixtures end to end
    fx = {name: (want, b, r) for name, want, b, r in fixtures()}
    by = {s["name"]: s for s in V["walk"]}
    chain = ["breach", "rekey", "spawn-replied", "root"]
    # the life-3 chain as the fixture files give it
    got = [fx[n][2][1] for n in chain]
    def same(a, b): return json.dumps(a, sort_keys=True) == json.dumps(b, sort_keys=True)
    scen = None
    for cand in ("life3-manual-ok",):
        norm = [dict(q, id=int(q["id"]), author=int(q["author"]), parent=None if q["parent"] is None else int(q["parent"])) for q in by[cand]["posts_tip_first"]]
        if same(norm, got): scen = cand
    o += "::  --- fixtures end to end: bytes -> +read-body -> +walk\n"
    o += "++  fix-chain\n" + lst("[want=@ud body=octs]", ["[%s [%s %s]]" % (ud(fx[n][0]), ud(len(fx[n][1])), cord(fx[n][1])) for n in chain])
    o += "++  fix-spawn  `[want=@ud body=octs]`[%s [%s %s]]\n" % (ud(fx["spawn"][0]), ud(len(fx["spawn"][1])), cord(fx["spawn"][1]))
    o += "++  fix-foreign  `[want=@ud body=octs]`[%s [%s %s]]\n" % (ud(fx["foreign"][0]), ud(len(fx["foreign"][1])), cord(fx["foreign"][1]))
    o += "++  fix-early  `[want=@ud body=octs]`[%s [%s %s]]\n" % (ud(fx["spawn-early"][0]), ud(len(fx["spawn-early"][1])), cord(fx["spawn-early"][1]))
    o += "++  fix-replied  `[want=@ud body=octs]`[%s [%s %s]]\n" % (ud(fx["spawn-replied"][0]), ud(len(fx["spawn-replied"][1])), cord(fx["spawn-replied"][1]))
    o += "++  fix-edited  `[want=@ud body=octs]`[%s [%s %s]]\n" % (ud(fx["edited"][0]), ud(len(fx["edited"][1])), cord(fx["edited"][1]))
    o += """++  fix-posts
  |=  l=(list [want=@ud body=octs])
  ^-  (list post)
  %%+  murn  l
  |=  [want=@ud body=octs]
  =/  r  (read-body want 200 `body)
  ?:(?=(%%post -.r) `post.r ~)
+$  res  (each (each proof @ud) flaw)
++  exp-of
  |=  n=@t
  ^-  (unit res)
  =/  l  (skim vec-walk |=(v=walk-vec =(n nam.v)))
  ?~(l ~ `exp.i.l)
++  test-fixture-chain
  =/  all   (fix-posts fix-chain)
  =/  root  (slag 3 all)
  =/  l1    (fix-posts ~[fix-spawn])
  ;:  weld
    (expect-eq !>(4) !>((lent all)))
    ::  add-by-URL of the life-3 tip, and the same with the claim
    (expect-eq !>(%s) !>(`(unit res)``(walk ~ all nym-of |)))
    (expect-eq !>((exp-of 'life3-claim-ok')) !>(`(unit res)``(walk `[id-who id-pas3] all nym-of |)))
    ::  one post at a time
    (expect-eq !>([%%& %%| 2.000.000.000.000.000.222]) !>((walk ~ (scag 1 all) nym-of |)))
    (expect-eq !>([%%& %%| 2.000.000.000.000.000.111]) !>((walk ~ (scag 2 all) nym-of |)))
    (expect-eq !>([%%& %%| 2.000.000.000.000.000.000]) !>((walk ~ (scag 3 all) nym-of |)))
    ::  life 1 from the spawn fixture
    (expect-eq !>((exp-of 'life1-claim-ok')) !>(`(unit res)``(walk `[id-who id-pas1] (weld l1 root) nym-of |)))
    (expect-eq !>((exp-of 'life1-manual-ok')) !>(`(unit res)``(walk ~ (weld l1 root) nym-of |)))
    ::  the old life-1 pass against the life-3 chain, and the reverse
    (expect-eq !>([%%| %%event-id]) !>((walk `[id-who id-pas1] all nym-of |)))
    (expect-eq !>([%%| %%event-id]) !>((walk `[id-who id-pas3] (weld l1 root) nym-of |)))
    ::  another account's copy of the spawn text; an edited spawn
    (expect-eq !>([%%| %%author]) !>((walk ~ (weld (fix-posts ~[fix-foreign]) root) nym-of |)))
    (expect-eq !>([%%| %%edited]) !>((walk ~ (weld (fix-posts ~[fix-edited]) root) nym-of |)))
  ==
++  test-fixture-fork
  ::  two %%spawn replies to one root with one signing key: both chains are
  ::  valid and name the SAME comet; the fork rule picks the earlier reply.
  ::  another account's reply is no branch at all
  =/  root   (slag 3 (fix-posts fix-chain))
  =/  late   (walk ~ (weld (fix-posts ~[fix-spawn]) root) nym-of |)
  =/  early  (walk ~ (weld (fix-posts ~[fix-early]) root) nym-of |)
  =/  three  (walk ~ (fix-posts fix-chain) nym-of |)
  ?.  &(?=([%%& %%& *] late) ?=([%%& %%& *] early) ?=([%%& %%& *] three))
    ['a fixture chain does not verify' ~]
  =/  a=proof  p.p.late
  =/  b=proof  p.p.early
  =/  c=proof  p.p.three
  ;:  weld
    (expect-eq !>((exp-of 'fork-early-manual-ok')) !>(`(unit res)``early))
    (expect-eq !>((exp-of 'fork-early-claim-ok')) !>(`(unit res)``(walk `[id-who id-pas0] (weld (fix-posts ~[fix-early]) root) nym-of |)))
    (expect-eq !>([id-who id-who id-who]) !>([who.a who.b who.c]))
    (expect-eq !>(|) !>(=(pas.a pas.b)))
    (expect-eq !>([1 1 3]) !>([life.point.a life.point.b life.point.c]))
    ::  the earlier reply wins, also against the longer chain; never the reverse
    (expect-eq !>(`relation`%%win) !>((relate chain.a chain.b)))
    (expect-eq !>(`relation`%%win) !>((relate chain.c chain.b)))
    (expect-eq !>(`relation`%%lose) !>((relate chain.b chain.a)))
    (expect-eq !>(`relation`%%lose) !>((relate chain.b chain.c)))
    ::  control: the life-3 chain only extends the life-1 chain
    (expect-eq !>(`relation`%%ahead) !>((relate chain.a chain.c)))
    (expect-eq !>(`relation`%%behind) !>((relate chain.c chain.a)))
    ::  the claim of one branch against the other branch's post
    (expect-eq !>([%%| %%event-id]) !>((walk `[id-who id-pas0] (weld (fix-posts ~[fix-spawn]) root) nym-of |)))
    (expect-eq !>([%%| %%event-id]) !>((walk `[id-who id-pas1] (weld (fix-posts ~[fix-early]) root) nym-of |)))
  ==
++  test-fixture-replies-decide-nothing
  ::  the same %%spawn post with a reply under it: the same proof, the count aside
  =/  root  (slag 3 (fix-posts fix-chain))
  =/  bare  (walk `[id-who id-pas1] (weld (fix-posts ~[fix-spawn]) root) nym-of |)
  =/  repl  (walk `[id-who id-pas1] (weld (fix-posts ~[fix-replied]) root) nym-of |)
  ?.  &(?=([%%& %%& *] bare) ?=([%%& %%& *] repl))
    ['a fixture chain does not verify' ~]
  =/  a=proof  p.p.bare
  =/  b=proof  p.p.repl
  ;:  weld
    (expect-eq !>([0 1]) !>([replies.a replies.b]))
    (expect-eq !>(a) !>(b(replies 0)))
    (expect-eq !>((exp-of 'tip-with-replies-ok')) !>(`(unit res)``repl))
  ==
--
""" % ("(exp-of '%s')" % scen if scen else "!!")
    assert scen, "fixture chain does not equal the life3-manual-ok scenario posts"
    return o

os.makedirs(OUT, exist_ok=True)
for name, fn in (("x-codec", gen_codec), ("x-post", gen_post), ("x-verify", gen_verify)):
    open(os.path.join(OUT, name + ".hoon"), "w").write(fn())
if "--selfcheck" in sys.argv:
    seen = {}
    for lit, b in LITS: seen[lit] = b
    rows = ["=(%s %s)" % (lit, ux(int.from_bytes(b, "little"))) for lit, b in seen.items() if b[-1] != 0]
    open(sys.argv[sys.argv.index("--selfcheck") + 1], "w").write(
        "=/  res=(list ?)\n  :~  " + "\n      ".join(rows) + "\n  ==\n[total=(lent res) bad=(lent (skip res |=(a=? a)))]\n")
print("ok", {k: os.path.getsize(os.path.join(OUT, k + ".hoon")) for k in ("x-codec", "x-post", "x-verify")}, "cords", len(LITS))
