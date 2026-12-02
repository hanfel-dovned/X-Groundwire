::  lib/x-json.hoon: JSON for the UI API (CONTRACT 4.6) and soft decoders
::  for POST bodies.  pure, total: no arm crashes on any input.
::
::    ids are JSON strings (they do not fit a double), ships are (scot %p ..)
::    strings, times are unix seconds (numbers), a missing value is null.
::
/-  *x
/+  *x-codec
|%
::  $env: structural mirror of env in lib/x-core (same faces, same order), so
::  this library builds without it.  only .now, .our and .reg are read
::
+$  env
  $:  now=@da  our=@p  eny=@uvJ
      reg=?
      nym-of=$-(@p (unit @t))
      lyfe=$-(@p (unit @ud))
      ryft=$-(@p (unit @ud))
  ==
::  --- leaves (j- prefix: a star import must not shadow $ship or +num:x-post)
++  j-obj   |=(l=(list [@t json]) ^-(json [%o (malt l)]))
++  j-num   |=(a=@ud ^-(json [%n (crip (a-co:co a))]))
++  j-id    |=(a=@ud ^-(json [%s (crip (a-co:co a))]))
++  j-ship  |=(w=@p ^-(json [%s (scot %p w)]))
++  j-tag   |=(t=@tas ^-(json [%s t]))
::  +j-secs: unix seconds; a date before 1970 is 0 (+unt:chrono would crash)
::
++  j-secs
  |=  d=@da
  ^-  json
  ?:  (lth d ~1970.1.1)  (j-num 0)
  (j-num (div (sub d ~1970.1.1) ~s1))
::  +j-fief: "a.b.c.d:port", or null (no fief, or one that is not %if)
::
++  j-fief
  |=  f=(unit fief)
  ^-  json
  ?.  ?=([~ %if *] f)  ~
  =/  o  |=(i=@ud (a-co:co (cut 3 [i 1] p.u.f)))
  [%s (crip "{(o 3)}.{(o 2)}.{(o 1)}.{(o 0)}:{(a-co:co q.u.f)}")]
::  --- objects
::  +ident-json: one entry of "ids".  .busy = a job for that ship is queued or running
::
++  ident-json
  |=  [who=@p i=ident busy=?]
  ^-  json
  =/  p  proof.i
  %-  j-obj
  :~  ['ship' (j-ship who)]
      ['nym' s+nym.p]
      ['status' (j-tag status.i)]
      ['attested' b+attested.i]
      ['accepted' b+accepted.i]
      ['loose' b+loose.i]
      ['source' (j-tag source.i)]
      ['checking' b+busy]
      ['x' (j-obj ~[['id' (j-id author.p)] ['handle' s+handle.p] ['name' s+name.p]])]
      ['root' (j-id root.p)]
      ['tip' (j-id tip.p)]
      ['chain' a+(turn chain.p j-id)]
      ['life' (j-num life.point.p)]
      ['rift' (j-num rift.point.p)]
      ['fief' (j-fief fief.point.p)]
      ['replies' (j-num replies.p)]
      ['first' (j-secs first.i)]
      ['checked' (j-secs checked.i)]
      ['due' (j-secs due.i)]
      ['strikes' (j-num strikes.i)]
      ['rival' ?~(rival.i ~ (j-id u.rival.i))]
      ['why' ?~(why.i ~ (j-tag u.why.i))]
  ==
::  +add-json: one entry of "adds"
::
++  add-json
  |=  a=added
  ^-  json
  %-  j-obj
  :~  ['tip' (j-id tip.a)]
      ['at' (j-secs at.a)]
      :-  'state'
      ?~  res.a  s+'pending'
      ?-  -.u.res.a
        %&  s+'verified'
        %|  s+'failed'
      ==
      ['ship' ?.(?=([~ %& *] res.a) ~ (j-ship p.u.res.a))]
      ['why' ?.(?=([~ %| *] res.a) ~ (j-tag p.u.res.a))]
  ==
::  +cold-json: one entry of "cold"
::
++  cold-json
  |=  [who=@p c=chill]
  ^-  json
  %-  j-obj
  :~  ['ship' (j-ship who)]
      ['why' (j-tag why.c)]
      ['tries' (j-num tries.c)]
      ['until' (j-secs until.c)]
      ['tip' (j-id tip.c)]
  ==
::  +own-json: the "own" object (CONTRACT 4.6).
::    .x     our pass is %x
::    .rec   our own record, if any;  .mine  the last failure of our own chain check
::    .jl .jr  jael /lyfe/our and /ryft/our
::  "none": .x is false.  "pending": no record and no failure.  "verified": a
::  %verified record with no failure.  "failed": anything else, with why.
::
++  own-json
  |=  [our=@p x=? rec=(unit ident) mine=(unit @tas) jl=(unit @ud) jr=(unit @ud)]
  ^-  json
  =/  nul=json  ~
  ?.  x
    %-  j-obj
    :~  ['ship' (j-ship our)]  ['x' b+|]  ['state' s+'none']  ['why' nul]
        ['life' nul]  ['rift' nul]  ['jael_life' nul]  ['jael_rift' nul]
        ['match' nul]  ['replies' nul]
    ==
  =/  why=(unit @tas)
    ?^  mine  mine
    ?~  rec  ~
    ?^  why.u.rec  why.u.rec
    ?:(?=(%verified status.u.rec) ~ `status.u.rec)
  %-  j-obj
  :~  ['ship' (j-ship our)]
      ['x' b+&]
      ['state' s+?^(why 'failed' ?~(rec 'pending' 'verified'))]
      ['why' ?~(why ~ (j-tag u.why))]
      ['life' ?~(rec ~ (j-num life.point.proof.u.rec))]
      ['rift' ?~(rec ~ (j-num rift.point.proof.u.rec))]
      ['jael_life' ?~(jl ~ (j-num u.jl))]
      ['jael_rift' ?~(jr ~ (j-num u.jr))]
      :-  'match'
      ?~  rec  ~
      b+&(=(`life.point.proof.u.rec jl) =(`rift.point.proof.u.rec jr))
      ['replies' ?~(rec ~ (j-num replies.proof.u.rec))]
  ==
::  +checking: the ships that have a job running or queued
::
++  checking
  |=  state=state-0
  ^-  (set @p)
  =/  subs=(list subject)
    %+  weld
      (turn ~(val by jobs.state) |=(j=job subject.j))
    (turn queue.state |=([s=subject =source accept=?] s))
  %-  silt
  %+  murn  subs
  |=  s=subject
  ?:(?=(%ship -.s) `who.s ~)
::  +state-json: the whole state object.  .own is built by the caller (it needs
::  jael).  .csrf is given only for the authenticated HTTP GET; the scry omits it.
::  "ids" excludes our own ship; lists are in ship order, "adds" newest first
::
++  state-json
  |=  [=env state=state-0 own=json csrf=(unit @t)]
  ^-  json
  =/  busy  (checking state)
  =/  low   |=([a=[p=@p *] b=[p=@p *]] (lth p.a p.b))
  %-  j-obj
  %+  weld
    `(list [@t json])`?~(csrf ~ ['csrf' s+u.csrf]~)
  ^-  (list [@t json])
  :~  ['our' (j-ship our.env)]
      ['now' (j-secs now.env)]
      ['registered' b+reg.env]
      ['test' b+!=('' base.state)]
      ['base' s+base.state]
      ['halt' ?~(halt.state ~ (j-secs u.halt.state))]
      ['refresh' (j-num (div refresh.state ~s1))]
      ['strict' b+strict.state]
      ['busy' (j-obj ~[['jobs' (j-num ~(wyt by jobs.state))] ['queued' (j-num (lent queue.state))]])]
      ['own' own]
      :-  'ids'
      :-  %a
      %+  murn  (sort ~(tap by ids.state) low)
      |=  [who=@p i=ident]
      ?:(=(who our.env) ~ `(ident-json who i (~(has in busy) who)))
      ['cold' a+(turn (sort ~(tap by cold.state) low) cold-json)]
      ['adds' a+(turn adds.state add-json)]
      ['block' a+(turn (sort ~(tap in block.state) lth) j-ship)]
  ==
::  --- soft decoders for POST bodies: ~ on anything unexpected
::  +plain: a JSON number that is a plain non-negative integer of at most 10 digits
::
++  plain
  |=  t=@t
  ^-  (unit @ud)
  =/  n  (met 3 t)
  ?:  |(=(0 n) (gth n 10))  ~
  ?:  &((gth n 1) =('0' (end 3 t)))  ~
  =/  i=@ud  0
  =/  acc=@ud  0
  |-  ^-  (unit @ud)
  ?:  =(i n)  `acc
  =/  c  (cut 3 [i 1] t)
  ?.  &((gte c '0') (lte c '9'))  ~
  $(i +(i), acc (add (mul 10 acc) (sub c '0')))
::  +de-add: {"tip":"<id>","accept":false}.  the id is a string, canonical,
::  1..max-id; "accept" may be left out (then false) but must be a boolean
::
++  de-add
  |=  jon=json
  ^-  (unit [tip=@ud accept=?])
  ?.  ?=([%o *] jon)  ~
  =/  t  (~(get by p.jon) 'tip')
  ?.  ?=([~ %s *] t)  ~
  ?~  id=(parse-id p.u.t)  ~
  =/  a  (~(get by p.jon) 'accept')
  ?~  a  `[u.id |]
  ?.  ?=([%b *] u.a)  ~
  `[u.id p.u.a]
::  +de-ship: {"ship":"~sampel-palnet"}
::
++  de-ship
  |=  jon=json
  ^-  (unit @p)
  ?.  ?=([%o *] jon)  ~
  =/  s  (~(get by p.jon) 'ship')
  ?.  ?=([~ %s *] s)  ~
  ?:  (gth (met 3 p.u.s) 64)  ~
  (slaw %p p.u.s)
::  +de-config: {"refresh":86400}, {"strict":true} or both.  ~ unless at least
::  one key is present and every one present is well-typed
::
++  de-config
  |=  jon=json
  ^-  (unit [refresh=(unit @ud) strict=(unit ?)])
  ?.  ?=([%o *] jon)  ~
  =/  r  (~(get by p.jon) 'refresh')
  =/  s  (~(get by p.jon) 'strict')
  ?:  &(?=(~ r) ?=(~ s))  ~
  =/  ref=(unit (unit @ud))
    ?~  r  `~
    ?.  ?=([%n *] u.r)  ~
    ?~  n=(plain p.u.r)  ~
    ``u.n
  ?~  ref  ~
  =/  str=(unit (unit ?))
    ?~  s  `~
    ?.  ?=([%b *] u.s)  ~
    ``p.u.s
  ?~  str  ~
  `[u.ref u.str]
--
