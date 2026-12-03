::  lib/x-core.hoon: the job machine of the %x agent.  pure: no scry, no bowl.
::
::    SPEC 5.4 (limits), 6 (admit, walk, settle), 7 (pin, fork rule, floor),
::    8 (refresh and withdrawal).  everything the agent decides is decided
::    here, so that it can be tested without a ship.
::
/-  *x
/+  *x-codec, *x-post, *x-verify
|%
+$  card  card:agent:gall
+$  env
  $:  now=@da  our=@p  eny=@uvJ
      reg=?                                     ::  a [our /writs] subscriber exists
      nym-of=$-(@p (unit @t))
      lyfe=$-(@p (unit @ud))                    ::  jael /lyfe/<who>
      ryft=$-(@p (unit @ud))                    ::  jael /ryft/<who>
      fyef=$-(@p (unit fief))                   ::  the fief jael holds for <who>
  ==
::  constants (SPEC 13)
::
++  max-jobs          4
++  max-packet-jobs   2
++  max-queue         64
++  max-packet-queue  32
++  max-ids           2.048
++  max-packet-ids    1.536
++  max-per-author    4
++  max-cold          1.024
++  max-block         1.024
++  max-adds          32
++  max-tries         3
++  deadline          ~s30
++  bucket-cap        60
++  packet-floor      21
++  bad-limit         5
++  halt-for          ~h1
++  refresh-default   ~d1
++  refresh-min       ~h1
++  refresh-max       ~d7
++  strike-gap        ~h1
++  strike-span       ~d1
++  strike-limit      3
++  edit-slack        ~m2
++  sweep-batch       4
++  tick-min          ~m1
++  max-base          128
++  max-post          4.096
::  card builders (exact nouns: CONTRACT 3.5)
::
::  +anex-card: built with +!< on purpose.  an eval binary's kernel has no
::  pki-domain lull, where the typed form is a nest-fail.  the noun is the same.
::
++  anex-card     !<(card [-:!>(*card) [%pass /anex %arvo %j %anex /writs]])
++  ruin-card     |=(who=@p ^-(card [%pass /ruin %arvo %j %ruin (silt ~[who])]))
++  verdict-card
  |=  [who=@p pon=point]
  ^-  card
  [%give %fact ~[/writs] %verdict !>(`verdict`[%x who `pon])]
::  +give-point: the point a verdict carries (SPEC 6.4).  .had is the fief
::  jael holds for the ship.  a point that would WITHDRAW it is given with
::  that fief kept (and the sponsor a fief needs): jael turns a withdrawal
::  into a %fief effect with no fief, and the release runtime dies on it
::
++  give-point
  |=  [who=@p pon=point had=(unit fief)]
  ^-  point
  ?:  |(?=(^ fief.pon) ?=(~ had))  pon
  pon(fief had, sponsor `who)
++  stale-card
  |=  who=@p
  ^-  card
  [%give %fact ~[/writs] %stale-notice !>(`stale-notice`[%x who])]
++  anew-card
  |=  pas=@
  ^-  card
  [%give %fact ~[/writs] %anew-response !>(`anew-response`[%x pas])]
::  +wir: /<tag>/<jid>/<pid>/<try>.  one wire per attempt: iris allows one
::  request per duct
::
++  wir
  |=  [tag=@tas jid=@ud pid=@ud try=@ud]
  ^-  path
  /[tag]/(scot %ud jid)/(scot %ud pid)/(scot %ud try)
++  fetch-cards
  |=  [now=@da base=@t jid=@ud pid=@ud try=@ud]
  ^-  (list card)
  =/  req=request:http
    :*  %'GET'
        (url base pid)
        ~[['user-agent' ua] ['accept' 'application/json']]
        ~
    ==
  =/  cfg=outbound-config:iris  *outbound-config:iris
  :~  [%pass (wir %f jid pid try) %arvo %i %request req cfg(redirects 0, retries 0)]
      [%pass (wir %t jid pid try) %arvo %b %wait (add now deadline)]
  ==
++  cancel-card
  |=  [jid=@ud pid=@ud try=@ud]
  ^-  card
  [%pass (wir %f jid pid try) %arvo %i %cancel-request ~]
++  rest-card
  |=  [jid=@ud pid=@ud try=@ud due=@da]
  ^-  card
  [%pass (wir %t jid pid try) %arvo %b %rest due]
++  tick-wait  |=(at=@da ^-(card [%pass /tick/(scot %da at) %arvo %b %wait at]))
++  tick-rest  |=(at=@da ^-(card [%pass /tick/(scot %da at) %arvo %b %rest at]))
::  +status-why: a %retry that X (not the transport) answered
::
++  status-why  |=(w=@tas ?=(?(%status-429 %status-5xx %status) w))
::  +xc: the door.  public arms: +admit (pure), +writ +enqueue +take +expire
::  +act +sweep (each ends with +retick).  the other arms are steps of those.
::
++  xc
  |_  [=env state=state-1]
  ++  test    !=('' base.state)
  ++  halted  ?~(halt.state | (lth now.env u.halt.state))
  ++  jitter  |=(who=@p `@dr`(mul ~s1 (mod (mug who) 3.600)))
  ++  ms-da   |=(ms=@ud `@da`(add ~1970.1.1 (div (mul ms ~s1) 1.000)))
  ::  +due-of: the next refresh.  an edit deadline only ever makes it earlier
  ::
  ++  due-of
    |=  [who=@p until=@ud]
    ^-  @da
    =/  d=@da  (add now.env (add refresh.state (jitter who)))
    =/  e=@da  (add (ms-da until) edit-slack)
    ?:((gth e now.env) (min d e) d)
  ++  claim-of
    |=  sub=subject
    ^-  (unit claim)
    ?:(?=(%ship -.sub) `[who.sub pas.sub] ~)
  ::  +tip-of: the id a job fetches first
  ::
  ++  tip-of
    |=  sub=subject
    ^-  @ud
    ?:  ?=(%tip -.sub)  tip.sub
    =/  sp  (split-pass pas.sub)
    ?~(sp 0 xtr.u.sp)
  ::  +busy: a job or a queue entry for the same ship (or the same bare tip)
  ::
  ++  busy
    |=  sub=subject
    ^-  ?
    =/  same
      |=  s=subject
      ^-  ?
      ?:  ?=(%ship -.sub)  &(?=(%ship -.s) =(who.s who.sub))
      &(?=(%tip -.s) =(tip.s tip.sub))
    ?|  (lien ~(val by jobs.state) |=(j=job (same subject.j)))
        (lien queue.state |=([s=subject *] (same s)))
    ==
  ::  +pinned: the job re-walks the pass we hold for that ship, and no packet
  ::  asked for it
  ::
  ++  pinned
    |=  j=job
    ^-  (unit [who=@p i=ident])
    ?:  ?=(%packet source.j)  ~
    =/  sub  subject.j
    ?.  ?=(%ship -.sub)  ~
    =/  f  (~(get by ids.state) who.sub)
    ?~  f  ~
    ?.  =(pas.sub pas.proof.u.f)  ~
    `[who.sub u.f]
  ::
  ::  --- admission (SPEC 6.1)
  ::
  ++  admit
    |=  [sub=subject src=source]
    ^-  (unit @tas)
    (admit-at sub src |)
  ::  +admit-at: .again = the entry is leaving the queue: A5 and A9 are skipped
  ::
  ++  admit-at
    |=  [sub=subject src=source again=?]
    ^-  (unit @tas)
    ?:  halted  `%halted
    ?-    -.sub
        %tip
      ?.  &((gte tip.sub 1) (lte tip.sub max-id))  `%bad-id
      ?:  &(!again (busy sub))  `%in-flight
      (room src again)
    ::
        %ship
      =/  who  who.sub
      ::  a comet is 65 to 128 bits.  +clan:title crashes on a wider atom
      ::
      ?.  &((gth (met 0 who) 64) (lte (met 0 who) 128))  `%not-comet
      ?:  &(=(who our.env) !=(%own src))  `%ours
      ?:  (~(has in block.state) who)  `%blocked
      =/  kno  (check-claim [who pas.sub] nym-of.env)
      ?:  ?=(%| -.kno)  `p.kno
      ?:  &(!again (busy sub))  `%in-flight
      ?.  ?=(%packet src)  (room src again)
      =/  col  (~(get by cold.state) who)
      ?:  &(?=(^ col) =(tip.u.col tip.p.kno) (lth now.env until.u.col))  `%cold
      =/  f  (~(get by ids.state) who)
      ?:  ?&  ?=(^ f)
              !=(tip.p.kno tip.proof.u.f)
              (lien chain.proof.u.f |=(i=@ud =(i tip.p.kno)))
          ==
        `%old
      ?:  ?&  ?=(^ f)
              ?=(%verified status.u.f)
              =(pas.sub pas.proof.u.f)
              =(`life.point.proof.u.f (lyfe.env who))
          ==
        `%known
      (room src again)
    ==
  ::  +room: A9
  ::
  ++  room
    |=  [src=source again=?]
    ^-  (unit @tas)
    ?:  again  ~
    ?:  (gte (lent queue.state) max-queue)  `%queue-full
    ?.  ?=(%packet src)  ~
    =/  n  (lent (skim queue.state |=([* s=source] ?=(%packet s))))
    ?:((gte n max-packet-queue) `%queue-full ~)
  ::  +drop: what a refused admission leaves behind
  ::
  ++  drop
    |=  [sub=subject src=source why=@tas]
    ^+  state
    ?:  &(?=(%known why) ?=(%ship -.sub))
      =/  f  (~(get by ids.state) who.sub)
      ?~  f  state
      state(ids (~(put by ids.state) who.sub u.f(attested &)))
    ?:  &(?=(%manual src) ?=(%tip -.sub))
      (log-add tip.sub |+why)
    state
  ::  +log-add: resolve the newest pending add-log entry for .tip
  ::
  ++  log-add
    |=  [tip=@ud out=(each @p @tas)]
    ^+  state
    =|  pre=(list added)
    =/  rest=(list added)  adds.state
    |-  ^+  state
    ?~  rest  state
    ?:  &(=(tip tip.i.rest) ?=(~ res.i.rest))
      state(adds (weld (flop pre) `(list added)`[i.rest(res `out) t.rest]))
    $(rest t.rest, pre [i.rest pre])
  ::
  ::  --- queue and jobs
  ::
  ++  enq
    |=  [sub=subject src=source]
    ^-  (quip card _state)
    =/  why  (admit sub src)
    ?^  why  [~ (drop sub src u.why)]
    =.  queue.state  (snoc queue.state [sub src])
    pump
  ::  +pick: the first queue entry that may start, and the queue without it
  ::
  ++  pick
    ^-  (unit [ent=[sub=subject src=source] que=(list [=subject =source])])
    =/  pak  (lent (skim ~(val by jobs.state) |=(j=job ?=(%packet source.j))))
    =|  pre=(list [=subject =source])
    =/  rest=(list [=subject =source])  queue.state
    |-
    ?~  rest  ~
    ?:  |(!?=(%packet source.i.rest) (lth pak max-packet-jobs))
      `[i.rest (weld (flop pre) t.rest)]
    $(rest t.rest, pre [i.rest pre])
  ++  pump
    ^-  (quip card _state)
    =|  caz=(list card)
    |-  ^-  (quip card _state)
    ?:  (gte ~(wyt by jobs.state) max-jobs)  [caz state]
    =/  nex  pick
    ?~  nex  [caz state]
    =.  queue.state  que.u.nex
    =/  sub=subject  sub.ent.u.nex
    =/  src=source   src.ent.u.nex
    =/  why  (admit-at sub src &)
    ?^  why  $(state (drop sub src u.why))
    ::  the packet floor is tested here, at the start, and nowhere else
    ::
    =.  bucket.state  refill
    ?:  &(?=(%packet src) (lth tokens.bucket.state packet-floor))  $
    =/  jid  next.state
    =.  next.state  +(jid)
    =.  jobs.state
      (~(put by jobs.state) jid `job`[sub src ~ ~ ~ now.env])
    =^  cuz  state  (fetch jid (tip-of sub) 1)
    $(caz (weld caz cuz))
  ::  +refill: one token per whole second; the fraction is carried
  ::
  ++  refill
    ^-  [tokens=@ud at=@da]
    =/  b  bucket.state
    ?:  (lte now.env at.b)  b
    =/  n  (div (sub now.env at.b) ~s1)
    =/  tok  (min bucket-cap (add tokens.b n))
    [tok ?:(=(tok bucket-cap) now.env (add at.b (mul n ~s1)))]
  ++  fetch
    |=  [jid=@ud pid=@ud try=@ud]
    ^-  (quip card _state)
    =/  j  (~(got by jobs.state) jid)
    ?:  halted  (fail jid (fall canary.j %halted))
    =.  bucket.state  refill
    ?:  =(0 tokens.bucket.state)  (fail jid (fall canary.j %busy))
    =.  tokens.bucket.state  (dec tokens.bucket.state)
    =.  jobs.state
      (~(put by jobs.state) jid j(out `[pid try (add now.env deadline)]))
    [(fetch-cards now.env base.state jid pid try) state]
  ::  +probe: fetch the canary; the job then ends with .tag whatever it says
  ::
  ++  probe
    |=  [jid=@ud j=job tag=@tas]
    ^-  (quip card _state)
    =.  jobs.state  (~(put by jobs.state) jid j(canary `tag))
    (fetch jid canary-id 1)
  ++  take-in
    |=  [jid=@ud pid=@ud try=@ud fet=fetched]
    ^-  (quip card _state)
    =/  ju  (~(get by jobs.state) jid)
    ?~  ju  `state
    ?~  out.u.ju  `state
    ?.  &(=(pid pid.u.out.u.ju) =(try try.u.out.u.ju))  `state
    =^  caz  state  (took jid u.ju fet)
    [[(rest-card jid pid try due.u.out.u.ju) caz] state]
  ++  expire-in
    |=  [jid=@ud pid=@ud try=@ud]
    ^-  (quip card _state)
    =/  ju  (~(get by jobs.state) jid)
    ?~  ju  `state
    ?~  out.u.ju  `state
    ?.  &(=(pid pid.u.out.u.ju) =(try try.u.out.u.ju))  `state
    =^  caz  state  (took jid u.ju [%retry %transport])
    [[(cancel-card jid pid try) caz] state]
  ::  +bump: one more failed canary; at the limit the breaker opens
  ::
  ++  bump
    ^+  state
    =.  bad.state  +(bad.state)
    ?.  (gte bad.state bad-limit)  state
    state(halt `(add now.env halt-for), bad 0)
  ::  +took: the answer to the one fetch job .j had in flight
  ::
  ++  took
    |=  [jid=@ud j=job fet=fetched]
    ^-  (quip card _state)
    =?  bad.state  ?=(%post -.fet)  0
    ?^  canary.j
      ::  the canary's answer.  never retried
      ::
      =/  tag=@tas  u.canary.j
      =^  caz  state
        ^-  (quip card _state)
        ?-    -.fet
            %post
          ?.  =(%gone tag)  `state
          =/  p  (pinned j)
          ?~  p  `state
          (strike who.u.p)
        ::
            %junk   [~ bump]
            %gone   [~ bump]
            %retry  ?:((status-why why.fet) [~ bump] `state)
        ==
      =^  cuz  state  (exit jid tag &)
      [(weld caz cuz) state]
    ?-    -.fet
        %post
      =.  got.j  (snoc got.j post.fet)
      =.  jobs.state  (~(put by jobs.state) jid j)
      =/  res  (walk (claim-of subject.j) got.j nym-of.env test)
      ?:  ?=(%| -.res)  (fail jid p.res)
      ?:  ?=(%| -.p.res)  (fetch jid p.p.res 1)
      (settle jid j p.p.res)
    ::
        %retry
      ?~  out.j  (fail jid %unreachable)
      ?:  (lth try.u.out.j max-tries)  (fetch jid pid.u.out.j +(try.u.out.j))
      ?:  &((status-why why.fet) !?=(%packet source.j))  (probe jid j %unreachable)
      (fail jid %unreachable)
    ::
        %junk
      ::  a junk tag can spell like a flaw (%text): it is never about the chain
      ::
      ?:  ?=(%packet source.j)  (exit jid why.fet |)
      (probe jid j why.fet)
    ::
        %gone
      =/  p  (pinned j)
      ?:  &(?=(^ p) ?=(%verified status.i.u.p))  (probe jid j %gone)
      (fail jid %gone)
    ==
  ::
  ::  --- job exits
  ::
  ++  fail  |=([jid=@ud why=@tas] (exit jid why &))
  ::  +exit: end job .jid in failure.  .chain: the tag is a finding about the
  ::  chain itself (only those may reach the negative cache)
  ::
  ++  exit
    |=  [jid=@ud why=@tas chain=?]
    ^-  (quip card _state)
    =/  ju  (~(get by jobs.state) jid)
    ?~  ju  pump
    =.  jobs.state  (~(del by jobs.state) jid)
    =^  caz  state  (blame u.ju why chain)
    =^  cuz  state  pump
    [(weld caz cuz) state]
  ::  +done: end job .jid in success
  ::
  ++  done
    |=  [jid=@ud j=job who=@p]
    ^-  (quip card _state)
    =.  jobs.state  (~(del by jobs.state) jid)
    =/  sub  subject.j
    =?  state  &(?=(%manual source.j) ?=(%tip -.sub))  (log-add tip.sub &+who)
    pump
  ::  +blame: record a failure, by source (SPEC 6.2)
  ::
  ++  blame
    |=  [j=job why=@tas chain=?]
    ^-  (quip card _state)
    =/  sub  subject.j
    ?:  ?=(%packet source.j)
      ::  a packet-sourced failure never touches a record
      ::
      ?.  ?=(%ship -.sub)  `state
      ?.  ?&  chain
              ?|  ?=(flaw why)
                  ?=(?(%gone %regress %conflict) why)
          ==  ==
        `state
      [~ (freeze who.sub (tip-of sub) why)]
    =?  mine.state  |(?=(%own source.j) &(?=(%ship -.sub) =(who.sub our.env)))
      `why
    =?  state  &(?=(%manual source.j) ?=(%tip -.sub))
      (log-add tip.sub |+why)
    =/  p  (pinned j)
    ?~  p  `state
    =/  who  who.u.p
    =/  was  status.i.u.p
    =.  ids.state  (~(put by ids.state) who i.u.p(why `why, tried now.env))
    =^  caz  state
      ^-  (quip card _state)
      ?:  &(=(%edited why) ?=(%verified was))  (strike who)
      `state
    ::  while strikes are pending on a verified record the strike schedule
    ::  owns .due
    ::
    =/  i  (~(got by ids.state) who)
    =?  ids.state  |(=(0 strikes.i) !?=(%verified status.i))
      %+  ~(put by ids.state)  who
      %=    i
          due
        ?:  ?=(?(%busy %halted %unreachable) why)  (add now.env strike-gap)
        (add now.env (add refresh.state (jitter who)))
      ==
    [caz state]
  ::  +freeze: a negative-cache entry, per (ship, tip)
  ::
  ++  freeze
    |=  [who=@p tip=@ud why=@tas]
    ^+  state
    =/  old  (~(get by cold.state) who)
    =/  n=@ud  ?:(&(?=(^ old) =(tip tip.u.old)) +(tries.u.old) 1)
    =/  ent=chill  [(add now.env (mul ~m1 (bex (min n 10)))) n why tip]
    ?:  |(?=(^ old) (lth ~(wyt by cold.state) max-cold))
      state(cold (~(put by cold.state) who ent))
    =.  cold.state
      %-  ~(gas by *(map @p chill))
      (skim ~(tap by cold.state) |=([* c=chill] (gth until.c now.env)))
    ?:  (gte ~(wyt by cold.state) max-cold)  state
    state(cold (~(put by cold.state) who ent))
  ::  +strike: one spaced observation of durable evidence (SPEC 8)
  ::
  ++  strike
    |=  who=@p
    ^-  (quip card _state)
    =/  f  (~(get by ids.state) who)
    ?~  f  `state
    =/  i  u.f
    ?:  &(?=(^ sick.i) (lth now.env (add last.u.sick.i strike-gap)))  `state
    =/  first=@da  ?~(sick.i now.env first.u.sick.i)
    =.  strikes.i  +(strikes.i)
    =.  sick.i  `[first now.env]
    ?:  ?&  (gte strikes.i strike-limit)
            (gte now.env (add first strike-span))
            ?=(%verified status.i)
            !=(who our.env)
            !halted
            reg.env
        ==
      =/  new=ident  i(status %stale, due (add now.env refresh.state))
      [~[(stale-card who)] state(ids (~(put by ids.state) who new))]
    =.  due.i
      ?:  =(1 strikes.i)  (add now.env strike-gap)
      (max (add now.env strike-gap) (add first strike-span))
    `state(ids (~(put by ids.state) who i))
  ::
  ::  --- policy (SPEC 6.3): the only place a verdict is built
  ::
  ++  settle
    |=  [jid=@ud j=job prf=proof]
    ^-  (quip card _state)
    =/  who  who.prf
    =/  f  (~(get by ids.state) who)
    ::  V1: our own chain.  a verdict would overwrite our own point.  only
    ::  the own-ship job records it: the record always describes the pass
    ::  this ship runs with
    ::
    ?:  =(who our.env)
      ?.  ?=(%own source.j)  (fail jid %ours)
      =.  state  (store prf f | %own ?~(f ~ rival.u.f))
      (done jid j who)
    ::  V2
    ::
    ?:  (~(has in block.state) who)  (fail jid %blocked)
    =/  jl  (lyfe.env who)
    =/  jr  (ryft.env who)
    =/  lyf=@ud  life.point.prf
    =/  ryf=@ud  rift.point.prf
    =/  same=?  ?~(f | =(pas.proof.u.f pas.prf))
    =/  att=?   |(?=(%packet source.j) ?~(f | &(same attested.u.f)))
    ::  the fork rule (SPEC 7.1): with a record, the pinned chain decides
    ::
    =/  rel=(unit relation)  ?~(f ~ `(relate chain.proof.u.f chain.prf))
    ::  V3: a stale claim.  with no record jael's numbers are the only floor
    ::
    =/  low=?
      ?~  rel  |((lth lyf (fall jl 0)) (lth ryf (fall jr 0)))
      ?=(%behind u.rel)
    ?:  low  (fail jid %regress)
    ::  V4: the later branch of a fork loses and is remembered as .rival.
    ::  (the same ids with another pass: X served other content.  never installed)
    ::
    ?:  &(?=(^ f) ?=([~ %lose] rel))
      =.  ids.state  (~(put by ids.state) who u.f(rival `tip.prf))
      (fail jid %conflict)
    ?:  &(?=([~ %same] rel) !same)  (fail jid %conflict)
    ::  V5: nothing new.  never re-give an identical point
    ::
    ?:  &(?=(^ f) same ?=(%verified status.u.f) =(jl `lyf))
      =/  i=ident
        %=  u.f
          checked   now.env
          tried     now.env
          due       (due-of who until.prf)
          strikes   0
          sick      ~
          why       ~
          attested  att
          source    ?:(?=(%manual source.j) %manual source.u.f)
            proof
          %=  proof.u.f
            handle   handle.prf
            name     name.prf
            created  created.prf
            replies  replies.prf
            until    until.prf
          ==
        ==
      =.  ids.state  (~(put by ids.state) who i)
      (done jid j who)
    ::  V7: room, only when a new record is needed
    ::
    =/  rom=(each (unit @p) @tas)  ?^(f &+~ (room-for j prf))
    ?:  ?=(%| -.rom)  (fail jid p.rom)
    ::  V9
    ::
    ?.  reg.env
      =^  caz  state  (fail jid %unregistered)
      [[anex-card caz] state]
    ::  V10, V11.  a fork switch replaces the pin: the earlier branch is
    ::  another pier, so the peer's flows are dropped first (%ruin), whatever
    ::  the source and whatever the two lives are
    ::
    =/  switch=?  ?=([~ %win] rel)
    =?  ids.state  ?=(^ p.rom)  (~(del by ids.state) u.p.rom)
    =/  src=source
      ?.  ?=(?(%refresh %own) source.j)  source.j
      ?~(f %manual source.u.f)
    =/  riv=(unit @ud)
      ?~  f  ~
      ?:(switch `tip.proof.u.f rival.u.f)
    =.  state  (store prf f att src riv)
    =/  caz=(list card)
      =/  ver  (verdict-card who (give-point who point.prf (fyef.env who)))
      ?:  |(switch &(!?=(%packet source.j) ?=(^ jr) (gth ryf u.jr)))
        ~[(ruin-card who) ver]
      ~[ver]
    =^  cuz  state  (done jid j who)
    [(weld caz cuz) state]
  ::  +store: the record of a chain that verified now.  .riv: the tip of a
  ::  losing fork branch, if one was seen
  ::
  ++  store
    |=  [prf=proof f=(unit ident) att=? src=source riv=(unit @ud)]
    ^+  state
    =/  who  who.prf
    =/  i=ident
      :*  prf  %verified  src  att
          ?~(f now.env first.u.f)  now.env  now.env  (due-of who until.prf)
          0  ~  riv  ~
      ==
    =.  ids.state   (~(put by ids.state) who i)
    =.  cold.state  (~(del by cold.state) who)
    =?  mine.state  =(who our.env)  ~
    state
  ::  +room-for: V7.  &+~ room; &+[~ who] room once .who is evicted; |+tag none.
  ::  a %verified record is never evicted
  ::
  ++  room-for
    |=  [j=job prf=proof]
    ^-  (each (unit @p) @tas)
    =/  all=(list [who=@p d=ident])  ~(tap by ids.state)
    =/  pak=?  ?=(%packet source.j)
    ?:  ?&  pak
            %+  gte
              (lent (skim all |=([* d=ident] =(author.proof.d author.prf))))
            max-per-author
        ==
      |+%author-full
    ?:  ?&  pak
            %+  gte
              (lent (skim all |=([* d=ident] ?=(%packet source.d))))
            max-packet-ids
        ==
      =/  v
        %-  oldest
        %+  skim  all
        |=([* d=ident] &(?=(%packet source.d) !?=(%verified status.d)))
      ?~(v |+%full &+v)
    ?:  (gte (lent all) max-ids)
      =/  v  (oldest (skim all |=([* d=ident] !?=(%verified status.d))))
      ?~(v |+%full &+v)
    &+~
  ++  oldest
    |=  l=(list [who=@p d=ident])
    ^-  (unit @p)
    ?~  l  ~
    =/  best=[who=@p d=ident]  i.l
    =/  rest=(list [who=@p d=ident])  t.l
    |-  ^-  (unit @p)
    ?~  rest  `who.best
    $(rest t.rest, best ?:((lth tried.d.i.rest tried.d.best) i.rest best))
  ::
  ::  --- operator actions (CONTRACT 4.4)
  ::
  ::  +quash: the cards that drop job .j's outstanding fetch
  ::
  ++  quash
    |=  [jid=@ud j=job]
    ^-  (list card)
    ?~  out.j  ~
    :~  (cancel-card jid pid.u.out.j try.u.out.j)
        (rest-card jid pid.u.out.j try.u.out.j due.u.out.j)
    ==
  ::  +purge: drop every job and queue entry for ship .who
  ::
  ++  purge
    |=  who=@p
    ^-  (quip card _state)
    =/  hit
      |=  s=subject
      ^-  ?
      &(?=(%ship -.s) =(who who.s))
    =.  queue.state  (skip queue.state |=([s=subject *] (hit s)))
    =/  out=(list [jid=@ud j=job])
      (skim ~(tap by jobs.state) |=([* j=job] (hit subject.j)))
    =/  caz=(list card)  (zing (turn out quash))
    |-  ^-  (quip card _state)
    ?~  out  [caz state]
    $(out t.out, jobs.state (~(del by jobs.state) jid.i.out))
  ::  +forget: the record stays (it is the floor); the point is withdrawn
  ::
  ++  forget
    |=  who=@p
    ^-  (quip card _state)
    =^  caz  state  (purge who)
    =/  f  (~(get by ids.state) who)
    =/  cuz=(list card)
      ?~  f  ~
      ?:  &(?=(%verified status.u.f) !=(who our.env) reg.env)
        ~[(stale-card who)]
      ~
    =?  ids.state  ?=(^ f)  (~(put by ids.state) who u.f(status %forgot))
    =^  cyz  state  pump
    [:(weld caz cuz cyz) state]
  ++  act-in
    |=  a=action
    ^-  (quip card _state)
    ?-    -.a
        %add
      =.  adds.state
        (scag max-adds `(list added)`[[tip.a now.env ~] adds.state])
      (enq [%tip tip.a] %manual)
    ::
        %recheck
      =/  f  (~(get by ids.state) who.a)
      ?~  f  `state
      =.  cold.state  (~(del by cold.state) who.a)
      (enq [%ship who.a pas.proof.u.f] ?:(=(who.a our.env) %own %manual))
    ::
        %forget  (forget who.a)
        %block
      ?:  ?&  !(~(has in block.state) who.a)
              (gte ~(wyt in block.state) max-block)
          ==
        `state
      =.  block.state  (~(put in block.state) who.a)
      (forget who.a)
    ::
        %unblock  `state(block (~(del in block.state) who.a))
        %refresh
      `state(refresh (max refresh-min (min refresh-max (mul ~s1 secs.a))))
    ::
        %api-base
      ?.  ?&  (lte (met 3 url.a) max-base)
              ?|  =('http://127.0.0.1:' (end [3 17] url.a))
                  =('http://localhost:' (end [3 17] url.a))
          ==  ==
        `state
      ?.  =('' base.state)  `state(base url.a)
      ::  entering test mode: withdraw and clear everything held.  one-way
      ::
      =/  caz=(list card)
        %+  murn  ~(tap by ids.state)
        |=  [who=@p i=ident]
        ^-  (unit card)
        ?.  &(?=(%verified status.i) !=(who our.env))  ~
        `(stale-card who)
      =/  cuz=(list card)  (zing (turn ~(tap by jobs.state) quash))
      =.  ids.state    ~
      =.  cold.state   ~
      =.  adds.state   ~
      =.  jobs.state   ~
      =.  queue.state  ~
      =.  mine.state   ~
      =.  base.state   url.a
      [(weld caz cuz) state]
    ==
  ::
  ::  --- refresh (SPEC 8)
  ::
  ++  sweep-in
    ^-  (quip card _state)
    =.  tick.state  ~
    =/  lis=(list [who=@p d=ident])
      %+  scag  sweep-batch
      %+  sort
        %+  skim  ~(tap by ids.state)
        |=([* d=ident] &(!?=(%forgot status.d) (lte due.d now.env)))
      |=([a=[* d=ident] b=[* d=ident]] (lth due.d.a due.d.b))
    =|  caz=(list card)
    |-  ^-  (quip card _state)
    ?~  lis  [caz state]
    =^  cuz  state
      (enq [%ship who.i.lis pas.proof.d.i.lis] ?:(=(who.i.lis our.env) %own %refresh))
    $(lis t.lis, caz (weld caz cuz))
  ::  +retick: keep one timer armed at the earliest due record, never sooner
  ::  than .tick-min from now
  ::
  ++  retick
    ^-  (quip card _state)
    =/  dues=(list @da)
      %+  murn  ~(val by ids.state)
      |=  i=ident
      ^-  (unit @da)
      ?:(?=(%forgot status.i) ~ `due.i)
    =/  old  tick.state
    ?~  dues
      ?~  old  `state
      [~[(tick-rest u.old)] state(tick ~)]
    =/  low=@da  (snag 0 (sort `(list @da)`dues lth))
    =/  want=@da  (max (add now.env tick-min) low)
    ::  an armed timer that is due first is kept; one in the past is dead
    ::
    ?:  &(?=(^ old) (lte u.old want) (gte u.old now.env))  `state
    :_  state(tick `want)
    ?~  old  ~[(tick-wait want)]
    ~[(tick-rest u.old) (tick-wait want)]
  ++  fin
    |=  [caz=(list card) sat=state-1]
    ^-  (quip card _state)
    =.  state  sat
    =^  cuz  state  retick
    [(weld caz cuz) state]
  ::
  ::  --- public arms
  ::
  ::  +writ: a %jael-writ.  the caller has checked sap.bowl and the domain.
  ::  there is no other source for a writ
  ::
  ++  writ     |=([who=@p pas=@] (enqueue [%ship who pas] %packet))
  ++  enqueue  |=([sub=subject src=source] (fin (enq sub src)))
  ++  take     |=([jid=@ud pid=@ud try=@ud fet=fetched] (fin (take-in jid pid try fet)))
  ++  expire   |=([jid=@ud pid=@ud try=@ud] (fin (expire-in jid pid try)))
  ++  act      |=(a=action (fin (act-in a)))
  ++  sweep    (fin sweep-in)
  --
--
