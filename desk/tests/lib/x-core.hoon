::  tests/lib/x-core.hoon: the job machine, with no ship behind it.
::
::    every step goes through +ok, which crashes the test if a job is left
::    without a fetch in flight, if a %verdict carries res=~, or if any other
::    mark than %verdict, %stale-notice, %anew-response is given on /writs.
::    identities are real (ed25519 keys, +fig names); the mnemonym is faked
::    with a constant, which +walk only ever compares.
::
/-  *x
/+  *test, *x-codec, *x-post, *x-verify, *x-core
=>
|%
++  t0     ~2026.12.1
++  root0  2.000.000.000.000.000.000
++  nyf    |=(@p `(unit @t)`[~ '.t'])
++  none   |=(@p `(unit @ud)`~)
++  nof    |=(@p `(unit fief)`~)
++  en0    `env`[t0 ~zod `@uvJ`0xbeef & nyf none none nof]
++  st0    `state-1`[%1 1 ~ ~ ~ ~ ~ ~ [60 t0] 0 ~ ~ ~ 0v0 ~d1 '']
::  keys and names
::
++  ugn-of  |=(n=@ pub:(luck:ed:crypto (shax (cat 3 'sgn-' (scot %ud n)))))
++  cry-of  |=(n=@ pub:(luck:ed:crypto (shax (cat 3 'cry-' (scot %ud n)))))
++  who-of  |=([n=@ root=@ud] `@p`(need (fig (ugn-of n) (make-dat 1 root))))
++  pas-of
  |=  [n=@ root=@ud c=@ tip=@ud]
  ^-  @
  (make-pass (ugn-of n) (cry-of c) (make-dat 1 root) tip)
::  posts
::
++  born  'Mon Nov 30 10:05:23 +0000 2026'
++  rot
  |=  [id=@ud aut=@ud]
  ^-  post
  [id aut 'alice' 'Alice' 'groundwire' ~ | 1 0 born]
++  evt
  |=  [id=@ud par=@ud aut=@ud o=op n=@ c=@ fef=(unit [@if @ud]) rep=@ud]
  ^-  post
  :*  id  aut  'alice'  'Alice'
      (event-text o '.t' (en-data [(ugn-of n) (cry-of c) fef]))
      `par  |  rep  0  ''
  ==
++  world
  |=  l=(list post)
  ^-  (map @ud fetched)
  (~(gas by *(map @ud fetched)) (turn l |=(p=post [id.p `fetched`[%post p]])))
++  cny  `post`[20 12 'jack' 'jack' 'just setting up my twttr' ~ | 9 0 '']
::  identity A: key 1 under root0, author 42
::
++  wa   (who-of 1 root0)
++  ta   (add root0 111)                        ::  %spawn, cry 1
++  tb   (add root0 222)                        ::  %breach, cry 2
++  pa   (pas-of 1 root0 1 ta)                  ::  life 1
++  pb   (pas-of 1 root0 2 tb)                  ::  life 2, rift 1
++  ra   (rot root0 42)
++  sa   (evt ta root0 42 %spawn 1 1 ~ 0)
++  sr   (evt ta root0 42 %spawn 1 1 ~ 1)       ::  the same post with a reply under it
++  ba   (evt tb ta 42 %breach 1 2 ~ 0)
++  w1   (world ~[ra sa])
++  w1r  (world ~[ra sr])
++  w2   (world ~[ra sr ba])
++  lyf  |=(n=@ud |=(w=@p `(unit @ud)`?:(=(w wa) `n ~)))
::  the other posts of A's account under root0 (SPEC 7.1).  all carry key 1,
::  so every chain below is a chain of the SAME comet .wa
::
++  te   (add root0 50)                         ::  %spawn, cry 5: an EARLIER reply to the root than .ta
++  tl   (add root0 112)                        ::  %spawn, cry 9: a LATER one
++  tc   (add root0 200)                        ::  %rekey, cry 3: an EARLIER reply to .ta than .tb
++  td   (add root0 300)                        ::  %rekey, cry 4: a LATER one
++  tf   (add root0 400)                        ::  %rekey, cry 6: event 2 of the .te branch
++  pe   (pas-of 1 root0 5 te)                  ::  life 1
++  pl   (pas-of 1 root0 9 tl)                  ::  life 1
++  pc   (pas-of 1 root0 3 tc)                  ::  life 2, rift 0
++  pd   (pas-of 1 root0 4 td)                  ::  life 2, rift 0
++  pf   (pas-of 1 root0 6 tf)                  ::  life 2, rift 0
++  se   (evt te root0 42 %spawn 1 5 ~ 0)
++  sl   (evt tl root0 42 %spawn 1 9 ~ 0)
++  rc   (evt tc ta 42 %rekey 1 3 ~ 0)
++  rd   (evt td ta 42 %rekey 1 4 ~ 0)
++  rf   (evt tf te 42 %rekey 1 6 ~ 0)
++  wf   (world ~[ra sr ba se sl rc rd rf])     ::  everything that is on X
++  pon                                         ::  the point of a fief-less chain
  |=  [ryf=@ud lyf=@ud pas=@]
  ^-  point
  [ryf lyf (my ~[[lyf [2 pas]]]) ~ ~]
++  rv   |=(caz=(list card) (skim (tags caz) |=(t=@tas ?=(?(%ruin %verdict %stale %anex) t))))
::  invariants
::
++  card-ok
  |=  c=card
  ^-  ?
  =/  n=*  c
  ?.  ?=([%give %fact [[%writs ~] ~] mar=@ typ=* dat=*] n)
    ?!  ?&  ?=([%give %fact pas=* *] n)
            (lien ;;((list path) pas.n) |=(p=path =(p /writs)))
        ==
  ?+  mar.n  |
    %verdict        ?=([@ @ ^] dat.n)
    %stale-notice   &
    %anew-response  &
  ==
++  ok
  |=  [caz=(list card) sat=state-1]
  ^-  [caz=(list card) sat=state-1]
  ?>  (levy ~(val by jobs.sat) |=(j=job ?=(^ out.j)))
  ?>  (levy caz card-ok)
  [caz sat]
::  steps
::
++  do-writ   |=([e=env s=state-1 who=@p pas=@] (ok (~(writ xc [e s]) who pas)))
++  do-act    |=([e=env s=state-1 a=action] (ok (~(act xc [e s]) a)))
++  do-sweep  |=([e=env s=state-1] (ok ~(sweep xc [e s])))
++  do-enq
  |=  [e=env s=state-1 sub=subject src=source]
  (ok (~(enqueue xc [e s]) sub src))
++  do-take
  |=  [e=env s=state-1 jid=@ud pid=@ud try=@ud fet=fetched]
  (ok (~(take xc [e s]) jid pid try fet))
++  do-exp
  |=  [e=env s=state-1 jid=@ud pid=@ud try=@ud]
  (ok (~(expire xc [e s]) jid pid try))
::  +run: answer every fetch in flight from .wor (a missing id is a 404)
::  until no job is left
::
++  run
  |=  [e=env s=state-1 wor=(map @ud fetched)]
  ^-  [caz=(list card) sat=state-1]
  =|  caz=(list card)
  =/  n=@ud  0
  |-  ^-  [caz=(list card) sat=state-1]
  ?:  (gth n 400)  ~|(%run-does-not-end !!)
  =/  jos  ~(tap by jobs.s)
  ?~  jos  [caz s]
  =/  out  (need out.q.i.jos)
  =/  fet  (~(gut by wor) pid.out `fetched`[%gone %not-found])
  =/  r  (do-take e s p.i.jos pid.out try.out fet)
  $(n +(n), s sat.r, caz (weld caz caz.r))
::  +writ-run, +act-run: one step, then +run
::
++  writ-run
  |=  [e=env s=state-1 who=@p pas=@ wor=(map @ud fetched)]
  ^-  [caz=(list card) sat=state-1]
  =/  a  (do-writ e s who pas)
  =/  b  (run e sat.a wor)
  [(weld caz.a caz.b) sat.b]
++  act-run
  |=  [e=env s=state-1 a=action wor=(map @ud fetched)]
  ^-  [caz=(list card) sat=state-1]
  =/  x  (do-act e s a)
  =/  y  (run e sat.x wor)
  [(weld caz.x caz.y) sat.y]
::  reading cards
::
++  tag-of
  |=  c=card
  ^-  @tas
  =/  n=*  c
  ?+  n  %other
    [%pass [%f *] %arvo %i %request *]         %fetch
    [%pass [%f *] %arvo %i %cancel-request *]  %cancel
    [%pass [%t *] %arvo %b %wait *]            %wait
    [%pass [%t *] %arvo %b %rest *]            %rest
    [%pass [%tick *] %arvo %b %wait *]         %tick
    [%pass [%tick *] %arvo %b %rest *]         %untick
    [%pass * %arvo %j %anex *]                 %anex
    [%pass * %arvo %j %ruin *]                 %ruin
    [%give %fact * %verdict *]                 %verdict
    [%give %fact * %stale-notice *]            %stale
    [%give %fact * %anew-response *]           %anew
  ==
::  +tags: what the cards are, without the refresh timer
::
++  tags
  |=  caz=(list card)
  ^-  (list @tas)
  (skip (turn caz tag-of) |=(t=@tas ?=(?(%tick %untick) t)))
++  has   |=([caz=(list card) t=@tas] (lien caz |=(c=card =(t (tag-of c)))))
++  num   |=([caz=(list card) t=@tas] (lent (skim caz |=(c=card =(t (tag-of c))))))
++  verdicts
  |=  caz=(list card)
  ^-  (list verdict)
  %+  murn  caz
  |=  c=card
  ^-  (unit verdict)
  =/  n=*  c
  ?.  ?=([%give %fact * %verdict typ=* dat=*] n)  ~
  `;;(verdict dat.n)
::  +pids: the post ids the cards ask X for
::
++  pids
  |=  caz=(list card)
  ^-  (list @ud)
  %+  murn  caz
  |=  c=card
  ^-  (unit @ud)
  =/  n=*  c
  ?.  ?=([%pass [%f jid=@ pid=@ try=@ ~] %arvo %i %request *] n)  ~
  `(slav %ud pid.n)
::  fake records, for the table tests
::
++  fake
  |=  [who=@p aut=@ud sta=status src=source at=@da]
  ^-  ident
  :*  `proof`[who 0 '.t' *point aut '' '' 1 2 ~[2] 0 0 '']
      sta  src  |  at  at  at  (add at ~d1)  0  ~  ~  ~
  ==
++  fakes
  |=  [n=@ud sta=status src=source]
  ^-  (map @p ident)
  =|  m=(map @p ident)
  =/  i=@ud  0
  |-  ^-  (map @p ident)
  ?:  =(i n)  m
  =/  who  `@p`(add (bex 100) i)
  $(i +(i), m (~(put by m) who (fake who (add 1.000 i) sta src t0)))
::  the state after A was verified from a packet at .t0 (life 1)
::
++  sa0  sat:(writ-run en0 st0 wa pa w1)
++  ida  |=(s=state-1 (~(got by ids.s) wa))
++  ms-of  |=(d=@da `@ud`(div (mul (sub d ~1970.1.1) 1.000) ~s1))
--
::  pinned as legs: an arm cannot be edited with %=
::
=/  en0  en0
=/  st0  st0
=/  sa0  sa0
=/  ra   ra
=/  sa   sa
=/  sr   sr
=/  ba   ba
=/  se   se
|%
::
::  --- the walk as jobs
::
++  test-one-fetch-at-a-time
  =/  a  (do-writ en0 st0 wa pa)
  =/  b  (do-take en0 sat.a 1 ta 1 [%post sa])
  =/  c  (do-take en0 sat.b 1 root0 1 [%post ra])
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%fetch %wait]) !>((tags caz.a)))
    (expect-eq !>(`(list @ud)`~[ta]) !>((pids caz.a)))
    (expect-eq !>(1) !>(~(wyt by jobs.sat.a)))
    (expect-eq !>(`(list @tas)`~[%rest %fetch %wait]) !>((tags caz.b)))
    (expect-eq !>(`(list @ud)`~[root0]) !>((pids caz.b)))
    (expect-eq !>(`(list @tas)`~[%rest %verdict]) !>((tags caz.c)))
    (expect-eq !>(0) !>(~(wyt by jobs.sat.c)))
    (expect-eq !>(58) !>(tokens.bucket.sat.c))
  ==
++  test-verdict-point-shape
  =/  a  (writ-run en0 st0 wa pa w1)
  =/  fef=(unit [@if @ud])  `[.203.0.113.7 31.337]
  =/  sf  (evt ta root0 42 %spawn 1 1 fef 0)
  =/  b  (writ-run en0 st0 wa pa (world ~[ra sf]))
  =/  i  (ida sat.a)
  ;:  weld
    %+  expect-eq
      !>(`(list verdict)`~[[%x wa `[0 1 (my ~[[1 [2 pa]]]) ~ ~]]])
    !>((verdicts caz.a))
  ::
    %+  expect-eq
      !>  ^-  (list verdict)
      ~[[%x wa `[0 1 (my ~[[1 [2 pa]]]) `wa `[%if .203.0.113.7 31.337]]]]
    !>((verdicts caz.b))
  ::
    (expect-eq !>([%verified %packet &]) !>([status source attested]:i))
    (expect-eq !>([pa ta root0 42 `(list @ud)`~[ta]]) !>([pas tip root author chain]:proof.i))
    ::  what the UI shows is kept: the ROOT post's handle, name and date
    (expect-eq !>(['alice' 'Alice' born 0]) !>([handle name created replies]:proof.i))
    (expect-eq !>([t0 t0 t0]) !>([first checked tried]:i))
    (expect-eq !>(&) !>(?=(^ tick.sat.a)))
    (expect-eq !>(1) !>((num caz.a %tick)))
  ==
++  test-duplicate-writ-absorbed
  =/  a  (do-writ en0 st0 wa pa)
  =/  b  (do-writ en0 sat.a wa pa)
  ;:  weld
    (expect-eq !>(`(unit @tas)`[~ %in-flight]) !>((~(admit xc [en0 sat.a]) [%ship wa pa] %packet)))
    (expect-eq !>(~) !>(caz.b))
    (expect-eq !>(sat.a) !>(sat.b))
    ::  control: with no job the same writ is admitted
    (expect-eq !>(`(unit @tas)`~) !>((~(admit xc [en0 st0]) [%ship wa pa] %packet)))
  ==
++  test-late-and-superseded-ignored
  =/  a  (do-writ en0 st0 wa pa)
  =/  b  (do-take en0 sat.a 1 ta 1 [%retry %transport])
  ;:  weld
    (expect-eq !>([~ sat.a]) !>((do-take en0 sat.a 2 ta 1 [%post sa])))
    (expect-eq !>([~ sat.a]) !>((do-take en0 sat.a 1 root0 1 [%post ra])))
    (expect-eq !>([~ sat.a]) !>((do-take en0 sat.a 1 ta 2 [%post sa])))
    (expect-eq !>([~ sat.a]) !>((do-exp en0 sat.a 1 ta 2)))
    ::  attempt 2 is in flight: the answer to attempt 1 is late
    (expect-eq !>([~ sat.b]) !>((do-take en0 sat.b 1 ta 1 [%post sa])))
    (expect-eq !>([~ sat.b]) !>((do-exp en0 sat.b 1 ta 1)))
    ::  control: the awaited answer moves the job
    (expect-eq !>(`(list @tas)`~[%rest %fetch %wait]) !>((tags caz:(do-take en0 sat.b 1 ta 2 [%post sa]))))
  ==
++  test-three-tries-then-unreachable
  =/  a  (do-writ en0 st0 wa pa)
  =/  b  (do-take en0 sat.a 1 ta 1 [%retry %status-5xx])
  =/  c  (do-exp en0 sat.b 1 ta 2)
  =/  d  (do-take en0 sat.c 1 ta 3 [%retry %status-429])
  ::  an operator job asks the canary after three status failures
  =/  m  (do-act en0 st0 [%add ta])
  =/  n  (do-take en0 sat.m 1 ta 1 [%retry %status])
  =/  o  (do-take en0 sat.n 1 ta 2 [%retry %status])
  =/  p  (do-take en0 sat.o 1 ta 3 [%retry %status])
  =/  q  (do-take en0 sat.p 1 20 1 [%post cny])
  ::  ... but not after a transport failure
  =/  u  (do-take en0 sat.o 1 ta 3 [%retry %transport])
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%rest %fetch %wait]) !>((tags caz.b)))
    (expect-eq !>(`(list @tas)`~[%cancel %fetch %wait]) !>((tags caz.c)))
    (expect-eq !>(`(list @tas)`~[%rest]) !>((tags caz.d)))
    (expect-eq !>([0 0 0]) !>([~(wyt by jobs.sat.d) ~(wyt by cold.sat.d) bad.sat.d]))
    (expect-eq !>(`(list @ud)`~[20]) !>((pids caz.p)))
    (expect-eq !>(`(list @tas)`~[%rest]) !>((tags caz.q)))
    (expect-eq !>(`(list added)`~[[ta t0 `|+%unreachable]]) !>(adds.sat.q))
    (expect-eq !>(`(list @tas)`~[%rest]) !>((tags caz.u)))
    (expect-eq !>(`(list added)`~[[ta t0 `|+%unreachable]]) !>(adds.sat.u))
  ==
++  test-junk-is-silence
  ::  %text is both a junk tag and a flaw: only the flaw goes cold
  =/  a  (writ-run en0 st0 wa pa (my ~[[ta `fetched`[%junk %text]]]))
  =/  bad=post  sa(text 'hello')
  =/  b  (writ-run en0 st0 wa pa (world ~[ra bad]))
  ::  an operator job asks the canary; a healthy canary leaves the breaker alone
  =/  c  (act-run en0 st0 [%add ta] (my ~[[ta `fetched`[%junk %empty-object]] [20 `fetched`[%post cny]]]))
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%fetch %wait %rest]) !>((tags caz.a)))
    (expect-eq !>([~ ~ ~ 0]) !>([ids cold jobs bad]:sat.a))
    (expect-eq !>(`(list @tas)`~[%fetch %wait %rest]) !>((tags caz.b)))
    (expect-eq !>(`(unit chill)`[~ (add t0 ~m2) 1 %text ta]) !>((~(get by cold.sat.b) wa)))
    (expect-eq !>(`(list @ud)`~[ta 20]) !>((pids caz.c)))
    (expect-eq !>(|) !>((has caz.c %verdict)))
    (expect-eq !>(`(list added)`~[[ta t0 `|+%empty-object]]) !>(adds.sat.c))
    (expect-eq !>(0) !>(bad.sat.c))
    ::  control: the same world with a good tip draws a verdict
    (expect-eq !>(&) !>((has caz:(writ-run en0 st0 wa pa w1) %verdict)))
  ==
++  test-gone-unpinned-is-silence
  =/  a  (writ-run en0 st0 wa pa ~)
  =/  b  (act-run en0 st0 [%add ta] ~)
  =/  c  (act-run en0 st0 [%add ta] w1)
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%fetch %wait %rest]) !>((tags caz.a)))
    (expect-eq !>(`(unit chill)`[~ (add t0 ~m2) 1 %gone ta]) !>((~(get by cold.sat.a) wa)))
    (expect-eq !>(~) !>(ids.sat.a))
    (expect-eq !>(`(list @ud)`~[ta]) !>((pids caz.b)))
    (expect-eq !>(`(list added)`~[[ta t0 `|+%gone]]) !>(adds.sat.b))
    ::  control: add-by-URL of a live chain
    (expect-eq !>(`(list added)`~[[ta t0 `&+wa]]) !>(adds.sat.c))
    (expect-eq !>(`(list verdict)`~[[%x wa `[0 1 (my ~[[1 [2 pa]]]) ~ ~]]]) !>((verdicts caz.c)))
    (expect-eq !>([%verified %manual |]) !>([status source attested]:(ida sat.c)))
  ==
::
::  --- strikes, canary, breaker
::
++  test-strikes-and-stale-notice
  =/  wor=(map @ud fetched)  (my ~[[ta `fetched`[%gone %tombstone]] [20 `fetched`[%post cny]]])
  =/  e  en0(lyfe (lyf 1))
  =/  t1  (add t0 ~d2)
  =/  a  (act-run e(now t1) sa0 [%recheck wa] wor)
  ::  30 minutes later: the same observation, not a second strike
  =/  b  (act-run e(now (add t1 ~m30)) sat.a [%recheck wa] wor)
  =/  c  (act-run e(now (add t1 ~h1)) sat.b [%recheck wa] wor)
  ::  a third strike inside 24 h withdraws nothing
  =/  d  (act-run e(now (add t1 ~h2)) sat.c [%recheck wa] wor)
  ::  the first one past 24 h does, once
  =/  f  (act-run e(now (add t1 ~h25)) sat.d [%recheck wa] wor)
  =/  g  (act-run e(now (add t1 ~h27)) sat.f [%recheck wa] wor)
  ::  the schedule's own path: strikes at 0, +1 h, +24 h
  =/  x  (act-run e(now (add t1 ~d1)) sat.c [%recheck wa] wor)
  ;:  weld
    (expect-eq !>(`(list @ud)`~[ta 20]) !>((pids caz.a)))
    (expect-eq !>([1 `[t1 t1] %verified `%gone (add t1 ~h1)]) !>([strikes sick status why due]:(ida sat.a)))
    ::  a failed check moves .tried, never .checked (the last time it verified)
    (expect-eq !>([t0 t1]) !>([checked tried]:(ida sat.a)))
    (expect-eq !>(%packet) !>(source:(ida sat.a)))
    (expect-eq !>([1 `[t1 t1]]) !>([strikes sick]:(ida sat.b)))
    (expect-eq !>([2 `[t1 (add t1 ~h1)] (add t1 ~d1)]) !>([strikes sick due]:(ida sat.c)))
    (expect-eq !>([3 %verified]) !>([strikes status]:(ida sat.d)))
    (expect-eq !>(0) !>((num :(weld caz.a caz.b caz.c caz.d) %stale)))
    (expect-eq !>(1) !>((num caz.f %stale)))
    (expect-eq !>([4 %stale]) !>([strikes status]:(ida sat.f)))
    (expect-eq !>(0) !>((num caz.g %stale)))
    (expect-eq !>(`(list @ud)`~[ta]) !>((pids caz.g)))
    (expect-eq !>(1) !>((num caz.x %stale)))
    (expect-eq !>([3 %stale]) !>([strikes status]:(ida sat.x)))
    (expect-eq !>(0) !>((num :(weld caz.a caz.b caz.c caz.d caz.f caz.g caz.x) %verdict)))
  ==
++  test-edited-is-a-strike
  =/  e  en0(lyfe (lyf 1), now (add t0 ~d2))
  =/  a  (act-run e sa0 [%recheck wa] (world ~[ra sa(edited &)]))
  ::  control: any other flaw is not
  =/  b  (act-run e sa0 [%recheck wa] (world ~[ra sa(text 'x')]))
  ;:  weld
    (expect-eq !>([1 `%edited %verified]) !>([strikes why status]:(ida sat.a)))
    (expect-eq !>([0 `%text %verified]) !>([strikes why status]:(ida sat.b)))
    (expect-eq !>(`(list @ud)`~[ta]) !>((pids caz.a)))
  ==
++  test-canary-not-post-is-no-strike
  =/  e  en0(lyfe (lyf 1), now (add t0 ~d2))
  =/  gon=(map @ud fetched)  (my ~[[ta `fetched`[%gone %not-found]]])
  =/  a  (act-run e sa0 [%recheck wa] (~(put by gon) 20 `fetched`[%junk %empty-object]))
  =/  b  (act-run e sa0 [%recheck wa] (~(put by gon) 20 `fetched`[%gone %not-found]))
  =/  c  (act-run e sa0 [%recheck wa] (~(put by gon) 20 `fetched`[%retry %status-5xx]))
  =/  d  (act-run e sa0 [%recheck wa] (~(put by gon) 20 `fetched`[%retry %transport]))
  ::  control
  =/  f  (act-run e sa0 [%recheck wa] (~(put by gon) 20 `fetched`[%post cny]))
  ;:  weld
    (expect-eq !>([0 1 `%gone]) !>([strikes:(ida sat.a) bad.sat.a why:(ida sat.a)]))
    (expect-eq !>([0 1]) !>([strikes:(ida sat.b) bad.sat.b]))
    (expect-eq !>([0 1]) !>([strikes:(ida sat.c) bad.sat.c]))
    ::  the canary is one attempt, and a transport failure does not count
    (expect-eq !>([0 0]) !>([strikes:(ida sat.d) bad.sat.d]))
    (expect-eq !>(`(list @ud)`~[ta 20]) !>((pids caz.d)))
    (expect-eq !>([1 0]) !>([strikes:(ida sat.f) bad.sat.f]))
  ==
++  test-packet-job-never-strikes
  ::  jael lost the point, so the writ is not %known
  =/  e  en0(now (add t0 ~d2))
  =/  wor=(map @ud fetched)  (my ~[[ta `fetched`[%gone %tombstone]] [20 `fetched`[%post cny]]])
  =/  a  (writ-run e sa0 wa pa wor)
  =/  b  (writ-run e sa0 wa pa (world ~[ra sa(edited &)]))
  ;:  weld
    (expect-eq !>(`(list @ud)`~[ta]) !>((pids caz.a)))
    (expect-eq !>((ida sa0)) !>((ida sat.a)))
    (expect-eq !>(`%gone) !>((bind (~(get by cold.sat.a) wa) |=(c=chill why.c))))
    (expect-eq !>((ida sa0)) !>((ida sat.b)))
    (expect-eq !>(`%edited) !>((bind (~(get by cold.sat.b) wa) |=(c=chill why.c))))
  ==
++  test-breaker
  =/  jun=(map @ud fetched)  (my ~[[ta `fetched`[%junk %empty-object]]])
  ::  five packet-sourced junk results: the breaker does not move
  =/  s  st0
  =/  i=@ud  0
  =/  pk
    |-  ^-  [n=@ud sat=state-1]
    ?:  =(i 5)  [0 s]
    =/  r  (writ-run en0 s wa pa jun)
    =/  x  $(i +(i), s sat.r)
    [(add n.x (lent (pids caz.r))) sat.x]
  ::  five operator jobs whose canary fails: it opens
  =/  s  st0
  =/  i=@ud  0
  =/  op
    |-  ^-  state-1
    ?:  =(i 5)  s
    $(i +(i), s sat:(act-run en0 s [%add ta] jun))
  =/  four  sat:(act-run en0 st0(bad 3) [%add ta] jun)
  ::  a record that is one observation short of a stale notice
  =/  ripe=state-1
    =/  i  (ida sa0)
    sa0(ids (my ~[[wa i(strikes 2, sick `[t0 t0])]]))
  =/  late  en0(now (add t0 ~d3), lyfe (lyf 1))
  ;:  weld
    (expect-eq !>([5 0 ~]) !>([n.pk bad.sat.pk halt.sat.pk]))
    (expect-eq !>([0 `(unit @da)`[~ (add t0 ~h1)]]) !>([bad.op halt.op]))
    (expect-eq !>(`(unit @tas)`[~ %halted]) !>((~(admit xc [en0 op]) [%ship wa pa] %packet)))
    (expect-eq !>(`(unit @tas)`~) !>((~(admit xc [en0(now (add t0 ~h1)) op]) [%ship wa pa] %packet)))
    (expect-eq !>([4 ~]) !>([bad.four halt.four]))
    ::  any %post resets the count
    (expect-eq !>(0) !>(bad:sat:(do-take en0 sat:(do-writ en0 st0(bad 4) wa pa) 1 ta 1 [%post sa])))
    ::  an open breaker blocks the stale notice; control: a closed one gives it
    (expect-eq !>(0) !>((num -:(~(strike xc [late ripe(halt `(add t0 ~d4))]) wa) %stale)))
    (expect-eq !>(1) !>((num -:(~(strike xc [late ripe]) wa) %stale)))
    (expect-eq !>(0) !>((num -:(~(strike xc [late(reg |) ripe]) wa) %stale)))
  ==
::
::  --- policy
::
++  test-v1-own-chain-gives-nothing
  =/  e  en0(our wa)
  =/  a  (do-enq e st0 [%ship wa pa] %own)
  =/  b  (run e sat.a w1)
  =/  c  (run e sat.a (world ~[ra sa(text 'x')]))
  ::  only the own-ship job records our own identity.  an operator add of a
  ::  post of our own thread (here the earlier branch of a fork) records
  ::  nothing: the record always describes the pass this ship runs with
  =/  d  (act-run e sat.b [%add te] wf)
  =/  f  (act-run e sat.b [%add ta] wf)
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%rest %fetch %wait %rest]) !>((tags caz.b)))
    (expect-eq !>([%verified %own ~]) !>([status:(ida sat.b) source:(ida sat.b) mine.sat.b]))
    (expect-eq !>([~ `(unit @tas)`[~ %text]]) !>([ids.sat.c mine.sat.c]))
    (expect-eq !>(`(unit @tas)`[~ %ours]) !>((~(admit xc [e st0]) [%ship wa pa] %packet)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.d)))
    (expect-eq !>(`(list added)`~[[te t0 `|+%ours]]) !>(adds.sat.d))
    (expect-eq !>([(ida sat.b) ~]) !>([(ida sat.d) mine.sat.d]))
    (expect-eq !>(`(list added)`~[[ta t0 `|+%ours]]) !>(adds.sat.f))
    (expect-eq !>((ida sat.b)) !>((ida sat.f)))
    ::  control: for a ship that is not us the same add installs that branch
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz:(act-run en0 st0 [%add te] wf))))
    ::  control: the same chain for a ship that is not us
    (expect-eq !>(&) !>((has caz:(writ-run en0 st0 wa pa w1) %verdict)))
  ==
++  test-v2-blocked
  =/  s  sat:(do-act en0 st0 [%block wa])
  =/  a  (act-run en0 s [%add ta] w1)
  ;:  weld
    (expect-eq !>(`(unit @tas)`[~ %blocked]) !>((~(admit xc [en0 s]) [%ship wa pa] %packet)))
    (expect-eq !>(|) !>((has caz.a %verdict)))
    (expect-eq !>(`(list added)`~[[ta t0 `|+%blocked]]) !>(adds.sat.a))
    (expect-eq !>(&) !>((has caz:(act-run en0 sat:(do-act en0 s [%unblock wa]) [%add ta] w1) %verdict)))
  ==
++  test-v3-regress
  ::  with no record jael's numbers are the only floor
  =/  a  (writ-run en0(lyfe (lyf 5)) st0 wa pa w1)
  =/  b  (writ-run en0(ryft (lyf 1)) st0 wa pa w1)
  ::  with a record the pinned chain decides (case c): life 2 is held, its
  ::  own first event comes by URL
  =/  two  sat:(writ-run en0 st0 wa pb w2)
  =/  c  (act-run en0 two [%add ta] w1r)
  ;:  weld
    (expect-eq !>([| ~]) !>([(has caz.a %verdict) ids.sat.a]))
    (expect-eq !>(`%regress) !>((bind (~(get by cold.sat.a) wa) |=(c=chill why.c))))
    (expect-eq !>([| ~]) !>([(has caz.b %verdict) ids.sat.b]))
    (expect-eq !>([2 1]) !>([life rift]:point:proof:(ida two)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.c)))
    (expect-eq !>(`(list added)`~[[ta t0 `|+%regress]]) !>(adds.sat.c))
    (expect-eq !>((ida two)) !>((ida sat.c)))
    ::  a replayed old attestation is dropped before any fetch
    (expect-eq !>(`(unit @tas)`[~ %old]) !>((~(admit xc [en0 two]) [%ship wa pa] %packet)))
    ::  control: with no floor the same chain is installed
    (expect-eq !>(&) !>((has caz:(writ-run en0 st0 wa pa w1) %verdict)))
    (expect-eq !>(&) !>((has caz:(act-run en0 st0 [%add ta] w1r) %verdict)))
  ==
++  test-v5-no-op
  =/  e  en0(lyfe (lyf 1), now (add t0 ~h3))
  =/  new=post  ra(handle 'alice2', name 'Alice B', created 'later')
  =/  a  (act-run e sa0 [%recheck wa] (world ~[new sr]))
  ::  a record installed by URL, then confirmed by a packet jael forwarded
  =/  man  sat:(act-run en0 st0 [%add ta] w1)
  =/  b  (do-writ e man wa pa)
  ::  jael lost the point: the same pass is given again
  =/  c  (act-run en0(now (add t0 ~h3)) sa0 [%recheck wa] w1)
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%fetch %wait %rest %fetch %wait %rest]) !>((tags caz.a)))
    (expect-eq !>([%manual (add t0 ~h3) (add t0 ~h3) t0 &]) !>([source checked tried first attested]:(ida sat.a)))
    ::  what is shown is refreshed: the reply count, the handle, the name, the date
    (expect-eq !>([1 'alice2' 'Alice B' 'later']) !>([replies handle name created]:proof:(ida sat.a)))
    (expect-eq !>(|) !>(attested:(ida man)))
    (expect-eq !>(`(unit @tas)`[~ %known]) !>((~(admit xc [e man]) [%ship wa pa] %packet)))
    (expect-eq !>([~ & ~]) !>([caz.b attested:(ida sat.b) jobs.sat.b]))
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz.c)))
  ==
++  test-replies-decide-nothing
  ::  anyone on X can reply to any post.  a tip with replies verifies exactly
  ::  as one without; the count is kept as information and nothing else
  =/  lots  (world ~[ra sa(replies 4.242)])
  =/  a  (writ-run en0 st0 wa pa w1)
  =/  b  (writ-run en0 st0 wa pa w1r)
  =/  c  (writ-run en0 st0 wa pa lots)
  =/  d  (act-run en0 st0 [%add ta] w1)
  =/  f  (act-run en0 st0 [%add ta] lots)
  ::  a life increase over a tip that had replies, to a tip that has replies
  =/  g  (writ-run en0 sat.b wa pb (world ~[ra sr ba(replies 3)]))
  ::  a refresh that finds replies, and one that finds none again
  =/  e  en0(lyfe (lyf 1), now (add t0 ~d2))
  =/  h  (run e sat:(do-sweep e sat.a) lots)
  =/  k  (run e sat:(do-sweep e sat.c) w1)
  ::  a %stale record whose tip has replies comes back like any other
  =/  sl=state-1
    =/  i  (ida sat.c)
    sat.c(ids (my ~[[wa i(status %stale)]]))
  =/  l  (act-run en0 sl [%recheck wa] lots)
  =/  strip  |=(i=ident i(replies.proof 0))
  ;:  weld
    (expect-eq !>(1) !>((lent (verdicts caz.a))))
    (expect-eq !>((verdicts caz.a)) !>((verdicts caz.b)))
    (expect-eq !>((verdicts caz.a)) !>((verdicts caz.c)))
    (expect-eq !>((tags caz.a)) !>((tags caz.c)))
    (expect-eq !>([0 1 4.242]) !>([replies:proof:(ida sat.a) replies:proof:(ida sat.b) replies:proof:(ida sat.c)]))
    (expect-eq !>((ida sat.a)) !>((strip (ida sat.b))))
    (expect-eq !>((ida sat.a)) !>((strip (ida sat.c))))
    (expect-eq !>([~ ~]) !>([cold.sat.b cold.sat.c]))
    (expect-eq !>((verdicts caz.d)) !>((verdicts caz.f)))
    (expect-eq !>((ida sat.d)) !>((strip (ida sat.f))))
    (expect-eq !>(`(list added)`~[[ta t0 `&+wa]]) !>(adds.sat.f))
    (expect-eq !>(`(list verdict)`~[[%x wa `(pon 1 2 pb)]]) !>((verdicts caz.g)))
    (expect-eq !>([2 3]) !>([life.point.proof replies.proof]:(ida sat.g)))
    (expect-eq !>([4.242 %verified ~ 0]) !>([replies.proof status why strikes]:(ida sat.h)))
    (expect-eq !>([0 %verified ~ 0]) !>([replies.proof status why strikes]:(ida sat.k)))
    (expect-eq !>(0) !>((num (weld caz.h caz.k) %verdict)))
    (expect-eq !>(0) !>((num :(weld caz.a caz.b caz.c caz.d caz.f caz.g caz.h caz.k caz.l) %stale)))
    (expect-eq !>(0) !>((num :(weld caz.a caz.b caz.c caz.d caz.f caz.g caz.h caz.k caz.l) %ruin)))
    (expect-eq !>([`(list @tas)`~[%verdict] %verified]) !>([(rv caz.l) status:(ida sat.l)]))
  ==
::
::  --- the fork rule (SPEC 7.1).  A's account posted, under root0:
::
::        root0 +- te (%spawn, EARLIER) -- tf (%rekey)
::              +- ta (%spawn) --------+- tc (%rekey, EARLIER)
::              |                      +- tb (%breach)
::              |                      +- td (%rekey, LATER)
::              +- tl (%spawn, LATER)
::
::      at each fork the earlier reply (the lower id) is the canonical child
::
++  test-fork-a-identical-chain
  ::  the chain we hold, shown again: by URL, by packet, by recheck
  =/  e  en0(lyfe (lyf 1), now (add t0 ~h3))
  =/  a  (act-run e sa0 [%add ta] wf)
  =/  b  (act-run e sa0 [%recheck wa] wf)
  ;:  weld
    (expect-eq !>(`(list @tas)`~) !>((rv caz.a)))
    (expect-eq !>(`(list added)`~[[ta (add t0 ~h3) `&+wa]]) !>(adds.sat.a))
    (expect-eq !>([pa `(list @ud)`~[ta] %manual (add t0 ~h3) t0 ~]) !>([pas.proof chain.proof source checked first rival]:(ida sat.a)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.b)))
    (expect-eq !>(`(unit @tas)`[~ %known]) !>((~(admit xc [e sa0]) [%ship wa pa] %packet)))
    ::  control: jael lost the point.  the same chain is given again, and a
    ::  chain that did not change is never a breach
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz:(act-run en0(now (add t0 ~h3)) sa0 [%add ta] wf))))
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz:(writ-run en0(now (add t0 ~h3)) sa0 wa pa wf))))
  ==
++  test-fork-b-pin-is-a-prefix
  ::  newer events on the chain we hold: a normal update, never a breach of
  ::  flows unless the rift itself went up
  =/  e  en0(lyfe (lyf 1), ryft (lyf 0))
  =/  a  (writ-run e sa0 wa pc wf)
  =/  b  (act-run e sa0 [%add tc] wf)
  =/  c  (writ-run e sa0 wa pb wf)
  =/  d  (act-run e sa0 [%add tb] wf)
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz.a)))
    (expect-eq !>(`(list verdict)`~[[%x wa `(pon 0 2 pc)]]) !>((verdicts caz.a)))
    (expect-eq !>([pc `(list @ud)`~[ta tc] ~ %verified t0]) !>([pas.proof chain.proof rival status first]:(ida sat.a)))
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz.b)))
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz.c)))
    ::  V10 as before: a rift increase that did not come from a packet
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz.d)))
    (expect-eq !>(`(list verdict)`~[[%x wa `(pon 1 2 pb)]]) !>((verdicts caz.d)))
  ==
++  test-fork-c-shown-is-a-prefix
  ::  an older state of the chain we hold: a stale claim, ignored
  =/  two  sat:(writ-run en0 st0 wa pc wf)
  =/  e  en0(lyfe (lyf 2))
  =/  a  (act-run e two [%add ta] wf)
  ::  a packet with that tip is not even fetched; with jael's point lost
  ::  (the writ then reaches the walk) the answer is the same
  =/  b  (writ-run e two wa pa wf)
  =/  c  (do-enq en0 two [%ship wa pa] %manual)
  =/  d  (run en0 sat.c wf)
  ;:  weld
    (expect-eq !>([`(list @ud)`~[ta tc] 2]) !>([chain.proof life.point.proof]:(ida two)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.a)))
    (expect-eq !>(`(list added)`~[[ta t0 `|+%regress]]) !>(adds.sat.a))
    (expect-eq !>((ida two)) !>((ida sat.a)))
    (expect-eq !>([~ two]) !>([caz.b sat.b]))
    (expect-eq !>(`(unit @tas)`[~ %old]) !>((~(admit xc [e two]) [%ship wa pa] %packet)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.d)))
    (expect-eq !>(pc) !>(pas:proof:(ida sat.d)))
    ::  control: the chain we hold, and one event more, are not stale
    (expect-eq !>(`(list added)`~[[tc t0 `&+wa]]) !>(adds:sat:(act-run e two [%add tc] wf)))
  ==
++  test-fork-d-the-later-branch-loses
  ::  the winner is held; the loser is shown.  at event 1 ...
  =/  e  en0(lyfe (lyf 1))
  =/  a  (writ-run e sa0 wa pl wf)
  =/  b  (act-run e sa0 [%add tl] wf)
  ::  ... and at event 2: .tc is held, .tb and .td are later replies to .ta
  =/  two  sat:(writ-run en0 st0 wa pc wf)
  =/  e2  en0(lyfe (lyf 2))
  =/  c  (writ-run e2 two wa pd wf)
  =/  d  (act-run e2 two [%add tb] wf)
  ::  the loser is LONGER than the winner, and at a higher life: .te is
  ::  held (life 1), the chain ta-tb (life 2) is shown
  =/  erl  sat:(writ-run en0 st0 wa pe wf)
  =/  f  (writ-run e erl wa pb wf)
  =/  g  (act-run e erl [%add tb] wf)
  ;:  weld
    (expect-eq !>(`(list @tas)`~) !>((rv caz.a)))
    (expect-eq !>([pa `(list @ud)`~[ta] `(unit @ud)`[~ tl] %verified]) !>([pas.proof chain.proof rival status]:(ida sat.a)))
    (expect-eq !>(`(unit chill)`[~ (add t0 ~m2) 1 %conflict tl]) !>((~(get by cold.sat.a) wa)))
    (expect-eq !>(`(unit @tas)`[~ %cold]) !>((~(admit xc [e sat.a]) [%ship wa pl] %packet)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.b)))
    (expect-eq !>(`(list added)`~[[tl t0 `|+%conflict]]) !>(adds.sat.b))
    (expect-eq !>([pa `(unit @ud)`[~ tl]]) !>([pas.proof rival]:(ida sat.b)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.c)))
    (expect-eq !>([pc `(unit @ud)`[~ td]]) !>([pas.proof rival]:(ida sat.c)))
    (expect-eq !>(`%conflict) !>((bind (~(get by cold.sat.c) wa) |=(c=chill why.c))))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.d)))
    (expect-eq !>(`(list added)`~[[tb t0 `|+%conflict]]) !>(adds.sat.d))
    (expect-eq !>([pc `(list @ud)`~[ta tc] `(unit @ud)`[~ tb]]) !>([pas.proof chain.proof rival]:(ida sat.d)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.f)))
    (expect-eq !>([pe `(list @ud)`~[te] 1 `(unit @ud)`[~ tb]]) !>([pas.proof chain.proof life.point.proof rival]:(ida sat.f)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.g)))
    (expect-eq !>(`(list added)`~[[tb t0 `|+%conflict]]) !>(adds.sat.g))
    ::  nothing above reached jael or touched a flow
    (expect-eq !>(0) !>((num :(weld caz.a caz.b caz.c caz.d caz.f caz.g) %ruin)))
    ::  control: a verifier that never saw the earlier branch takes the later
    ::  one (the stated limitation: a by-id reader cannot list replies)
    (expect-eq !>(`(list verdict)`~[[%x wa `(pon 0 1 pl)]]) !>((verdicts caz:(writ-run en0 st0 wa pl wf))))
    (expect-eq !>(`(list verdict)`~[[%x wa `(pon 0 2 pd)]]) !>((verdicts caz:(writ-run en0 st0 wa pd wf))))
    (expect-eq !>(`(list verdict)`~[[%x wa `(pon 1 2 pb)]]) !>((verdicts caz:(act-run en0 st0 [%add tb] wf))))
  ==
++  test-fork-d-the-earlier-branch-wins
  ::  the loser is held; the winner is shown.  at event 1, equal life,
  ::  another key: the pin is REPLACED, and jael gets %ruin, then the verdict
  =/  e  en0(lyfe (lyf 1), ryft (lyf 0))
  =/  a  (writ-run e sa0 wa pe wf)
  =/  b  (act-run e(now (add t0 ~h3)) sa0 [%add te] wf)
  ::  at event 2: ta-tb (life 2, rift 1) is held, ta-tc (life 2, rift 0) is
  ::  shown.  equal life, LOWER rift
  =/  two  sat:(writ-run en0 st0 wa pb wf)
  =/  e2  en0(lyfe (lyf 2), ryft (lyf 1))
  =/  c  (writ-run e2 two wa pc wf)
  =/  d  (act-run e2 two [%add tc] wf)
  ::  the winner is SHORTER than the loser: ta-tb (life 2, rift 1) is
  ::  held, .te (life 1, rift 0) is shown.  LOWER life and LOWER rift than
  ::  the point jael holds
  =/  f  (act-run e2 two [%add te] wf)
  =/  g  (do-enq en0 two [%ship wa pe] %packet)
  =/  h  (run e2 sat.g wf)
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz.a)))
    (expect-eq !>(&) !>((lien caz.a |=(c=card =(c (ruin-card wa))))))
    (expect-eq !>(`(list verdict)`~[[%x wa `(pon 0 1 pe)]]) !>((verdicts caz.a)))
    (expect-eq !>([pe te `(list @ud)`~[te] `(unit @ud)`[~ ta]]) !>([pas.proof tip.proof chain.proof rival]:(ida sat.a)))
    (expect-eq !>([%verified %packet & t0 ~]) !>([status source attested first why]:(ida sat.a)))
    (expect-eq !>(~) !>(cold.sat.a))
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz.b)))
    (expect-eq !>(`(list verdict)`~[[%x wa `(pon 0 1 pe)]]) !>((verdicts caz.b)))
    (expect-eq !>(`(list added)`~[[te (add t0 ~h3) `&+wa]]) !>(adds.sat.b))
    ::  the old pin was attested; this pass came from X alone
    (expect-eq !>([pe %manual | t0 (add t0 ~h3) `(unit @ud)`[~ ta]]) !>([pas.proof source attested first checked rival]:(ida sat.b)))
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz.c)))
    (expect-eq !>(`(list verdict)`~[[%x wa `(pon 0 2 pc)]]) !>((verdicts caz.c)))
    (expect-eq !>([pc `(list @ud)`~[ta tc] `(unit @ud)`[~ tb]]) !>([pas.proof chain.proof rival]:(ida sat.c)))
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz.d)))
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz.f)))
    (expect-eq !>(`(list verdict)`~[[%x wa `(pon 0 1 pe)]]) !>((verdicts caz.f)))
    (expect-eq !>([pe `(list @ud)`~[te] [0 1] `(unit @ud)`[~ tb]]) !>([pas.proof chain.proof [rift life]:point.proof rival]:(ida sat.f)))
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz.h)))
    (expect-eq !>(`(list verdict)`~[[%x wa `(pon 0 1 pe)]]) !>((verdicts caz.h)))
    ::  exactly one %ruin, for that ship, before the one verdict
    (expect-eq !>([1 1]) !>([(num caz.f %ruin) (num caz.f %verdict)]))
    (expect-eq !>(&) !>((lien caz.f |=(c=card =(c (ruin-card wa))))))
    ::  control: the same chains on a verifier that holds nothing are plain installs
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz:(writ-run en0 st0 wa pe wf))))
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz:(act-run en0 st0 [%add tc] wf))))
  ==
++  test-a-held-fief-is-never-withdrawn
  ::  SPEC 6.4: jael holds a fief for the ship and the chain to install
  ::  states none.  the verdict carries the HELD fief (with the sponsor a
  ::  fief needs): a point without it makes jael withdraw the route, and
  ::  the release runtime dies on that effect.  the record says what the
  ::  thread says
  =/  old=fief  [%if .203.0.113.7 31.337]
  =/  hel  |=(w=@p `(unit fief)`?:(=(w wa) `old ~))
  =/  kep=point  [0 1 (my ~[[1 [2 pe]]]) `wa `old]
  ::  a fork switch to a branch with no fief (packet, then by URL)
  =/  e  en0(lyfe (lyf 1), ryft (lyf 0), fyef hel)
  =/  a  (writ-run e sa0 wa pe wf)
  =/  b  (act-run e sa0 [%add te] wf)
  ::  a plain update (case b): the newer event states no fief
  =/  c  (writ-run e sa0 wa pb w2)
  ::  a first install while jael still holds a fief (the record was lost)
  =/  d  (writ-run en0(fyef hel) st0 wa pa w1)
  ::  the chain states a fief of its own: that one is given, whatever is held
  =/  new=(unit [@if @ud])  `[.198.51.100.9 4.000]
  =/  f  (writ-run en0(fyef hel) st0 wa pa (world ~[ra (evt ta root0 42 %spawn 1 1 new 0)]))
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz.a)))
    (expect-eq !>(`(list verdict)`~[[%x wa `kep]]) !>((verdicts caz.a)))
    (expect-eq !>([pe `(unit fief)`~ `(unit @p)`~]) !>([pas.proof fief.point.proof sponsor.point.proof]:(ida sat.a)))
    (expect-eq !>(`(list verdict)`~[[%x wa `kep]]) !>((verdicts caz.b)))
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz.c)))
    %+  expect-eq
      !>(`(list verdict)`~[[%x wa `[1 2 (my ~[[2 [2 pb]]]) `wa `old]]])
    !>((verdicts caz.c))
    (expect-eq !>(`(unit fief)`~) !>(fief.point.proof:(ida sat.c)))
    %+  expect-eq
      !>(`(list verdict)`~[[%x wa `[0 1 (my ~[[1 [2 pa]]]) `wa `old]]])
    !>((verdicts caz.d))
    %+  expect-eq
      !>(`(list verdict)`~[[%x wa `[0 1 (my ~[[1 [2 pa]]]) `wa `[%if .198.51.100.9 4.000]]]])
    !>((verdicts caz.f))
    ::  +give-point alone: nothing held, or a fief stated: the point as it is
    (expect-eq !>((pon 0 1 pa)) !>((give-point wa (pon 0 1 pa) ~)))
    (expect-eq !>(kep) !>((give-point wa (pon 0 1 pe) `old)))
    (expect-eq !>(kep(fief `[%if .1.2.3.4 5])) !>((give-point wa kep(fief `[%if .1.2.3.4 5]) `old)))
    ::  control: jael holds nothing, the same switch gives the bare point
    (expect-eq !>(`(list verdict)`~[[%x wa `(pon 0 1 pe)]]) !>((verdicts caz:(writ-run e(fyef nof) sa0 wa pe wf))))
  ==
++  test-fork-order-of-arrival-does-not-matter
  ::  loser first then winner, and winner first then loser, end with the
  ::  same pin and the same point in jael
  =/  e  en0(lyfe (lyf 1), ryft (lyf 0))
  =/  lw  (writ-run e sat:(writ-run en0 st0 wa pl wf) wa pe wf)
  =/  wl  (writ-run e sat:(writ-run en0 st0 wa pe wf) wa pl wf)
  ::  three branches at event 1, in every order: .te always ends up pinned
  =/  go
    |=  l=(list @)
    ^-  state-1
    =/  s  st0
    |-  ^-  state-1
    ?~  l  s
    $(l t.l, s sat:(writ-run en0 s wa i.l wf))
  =/  end  |=(l=(list @) [pas.proof chain.proof]:(ida (go l)))
  ;:  weld
    (expect-eq !>([pe `(list @ud)`~[te]]) !>([pas.proof chain.proof]:(ida sat.lw)))
    (expect-eq !>([pe `(list @ud)`~[te]]) !>([pas.proof chain.proof]:(ida sat.wl)))
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz.lw)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.wl)))
    (expect-eq !>([`(unit @ud)`[~ tl] `(unit @ud)`[~ tl]]) !>([rival:(ida sat.lw) rival:(ida sat.wl)]))
    (expect-eq !>([pe `(list @ud)`~[te]]) !>((end ~[pa pl pe])))
    (expect-eq !>([pe `(list @ud)`~[te]]) !>((end ~[pl pa pe])))
    (expect-eq !>([pe `(list @ud)`~[te]]) !>((end ~[pe pa pl])))
    (expect-eq !>([pe `(list @ud)`~[te]]) !>((end ~[pa pe pl])))
    (expect-eq !>([pe `(list @ud)`~[te]]) !>((end ~[pb pd pc pl pe pa])))
    ::  and the same at event 2, when the event-1 fork is never shown
    (expect-eq !>([pc `(list @ud)`~[ta tc]]) !>((end ~[pb pd pc])))
    (expect-eq !>([pc `(list @ud)`~[ta tc]]) !>((end ~[pc pb pd])))
    (expect-eq !>([pc `(list @ud)`~[ta tc]]) !>((end ~[pa pd pb pc pa])))
    ::  control: without the winner the pin is the best branch that was shown
    (expect-eq !>([pa `(list @ud)`~[ta]]) !>((end ~[pl pa])))
    (expect-eq !>([pb `(list @ud)`~[ta tb]]) !>((end ~[pd pb])))
  ==
++  test-fork-after-a-switch
  =/  e  en0(lyfe (lyf 1), ryft (lyf 0))
  =/  sw  sat:(writ-run e sa0 wa pe wf)
  ::  the loser again, and the loser's own longer chain: both ignored
  =/  a  (writ-run e sw wa pa wf)
  =/  b  (writ-run e sat.a wa pb wf)
  =/  c  (act-run e sw [%add tb] wf)
  ::  the winner's next event is a normal update, with no %ruin
  =/  d  (writ-run e sw wa pf wf)
  ::  the winner again is nothing new
  =/  f  (act-run e sw [%add te] wf)
  ;:  weld
    (expect-eq !>(`(list @tas)`~) !>((rv caz.a)))
    (expect-eq !>([pe `(unit @ud)`[~ ta]]) !>([pas.proof rival]:(ida sat.a)))
    (expect-eq !>(`(unit chill)`[~ (add t0 ~m2) 1 %conflict ta]) !>((~(get by cold.sat.a) wa)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.b)))
    (expect-eq !>([pe `(unit @ud)`[~ tb]]) !>([pas.proof rival]:(ida sat.b)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.c)))
    (expect-eq !>(`(list added)`~[[tb t0 `|+%conflict]]) !>(adds.sat.c))
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz.d)))
    (expect-eq !>(`(list verdict)`~[[%x wa `(pon 0 2 pf)]]) !>((verdicts caz.d)))
    (expect-eq !>([pf `(list @ud)`~[te tf] `(unit @ud)`[~ ta]]) !>([pas.proof chain.proof rival]:(ida sat.d)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.f)))
    (expect-eq !>(`(list added)`~[[te t0 `&+wa]]) !>(adds.sat.f))
  ==
++  test-fork-switch-needs-jael-and-room-rules
  =/  e  en0(lyfe (lyf 1), ryft (lyf 0))
  ::  V9: jael is not listening.  nothing is given and the pin stays
  =/  a  (writ-run e(reg |) sa0 wa pe wf)
  ::  V2: a blocked ship
  =/  blk  sa0(block (silt ~[wa]))
  =/  b  (act-run e blk [%add te] wf)
  ::  a %stale and a %forgot record are still the pin: the later branch
  ::  loses against them, the earlier one replaces them
  =/  sl=state-1
    =/  i  (ida sa0)
    sa0(ids (my ~[[wa i(status %stale)]]))
  =/  fo=state-1
    =/  i  (ida sa0)
    sa0(ids (my ~[[wa i(status %forgot)]]))
  =/  c  (act-run en0 sl [%add tl] wf)
  =/  d  (act-run en0 sl [%add te] wf)
  =/  f  (act-run en0 fo [%add tl] wf)
  =/  g  (act-run en0 fo [%add te] wf)
  ::  the table is full of verified records: a switch needs no new place
  =/  full=state-1  sa0(ids (~(put by (fakes max-packet-ids %verified %packet)) wa (ida sa0)))
  =/  h  (writ-run e full wa pe wf)
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%anex]) !>((rv caz.a)))
    (expect-eq !>([(ida sa0) ~]) !>([(ida sat.a) cold.sat.a]))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.b)))
    (expect-eq !>(`(list added)`~[[te t0 `|+%blocked]]) !>(adds.sat.b))
    (expect-eq !>((ida sa0)) !>((ida sat.b)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.c)))
    (expect-eq !>([pa %stale `(unit @ud)`[~ tl]]) !>([pas.proof status rival]:(ida sat.c)))
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz.d)))
    (expect-eq !>([pe %verified `(unit @ud)`[~ ta]]) !>([pas.proof status rival]:(ida sat.d)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.f)))
    (expect-eq !>([pa %forgot]) !>([pas.proof status]:(ida sat.f)))
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz.g)))
    (expect-eq !>([pe %verified]) !>([pas.proof status]:(ida sat.g)))
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz.h)))
    (expect-eq !>([+(max-packet-ids) pe]) !>([~(wyt by ids.sat.h) pas:proof:(ida sat.h)]))
    ::  control: registered and not blocked, the same writ switches
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz:(writ-run e sa0 wa pe wf))))
  ==
++  test-fork-only-the-authors-valid-events-are-branches
  =/  e  en0(lyfe (lyf 1), ryft (lyf 0))
  =/  wor  |=(p=post (~(put by wf) te `fetched`[%post p]))
  ::  an earlier reply to the root by ANOTHER account, with the very text
  ::  the author would post: not a candidate at all
  =/  a  (act-run e sa0 [%add te] (wor se(author 43)))
  =/  b  (writ-run e sa0 wa pe (wor se(author 43)))
  ::  the author's own earlier reply that is not an event, or was edited
  =/  c  (act-run e sa0 [%add te] (wor se(text 'thanks!')))
  =/  d  (act-run e sa0 [%add te] (wor se(edited &)))
  =/  f  (writ-run e sa0 wa pe (wor se(edited &)))
  ::  an earlier post that is not a reply to the same parent
  =/  g  (act-run e sa0 [%add te] (wor se(parent `(add root0 7))))
  =/  rg=(unit (each @p @tas))  res:(snag 0 adds.sat.g)
  ;:  weld
    (expect-eq !>(`(list @tas)`~) !>((rv caz.a)))
    (expect-eq !>(`(list added)`~[[te t0 `|+%author]]) !>(adds.sat.a))
    (expect-eq !>((ida sa0)) !>((ida sat.a)))
    (expect-eq !>(`(list @tas)`~) !>((rv caz.b)))
    (expect-eq !>((ida sa0)) !>((ida sat.b)))
    (expect-eq !>(`%author) !>((bind (~(get by cold.sat.b) wa) |=(c=chill why.c))))
    (expect-eq !>(`(list added)`~[[te t0 `|+%text]]) !>(adds.sat.c))
    (expect-eq !>((ida sa0)) !>((ida sat.c)))
    (expect-eq !>(`(list added)`~[[te t0 `|+%edited]]) !>(adds.sat.d))
    (expect-eq !>((ida sa0)) !>((ida sat.d)))
    (expect-eq !>((ida sa0)) !>((ida sat.f)))
    (expect-eq !>(`(unit (each @p @tas))`[~ |+%gone]) !>(rg))
    (expect-eq !>((ida sa0)) !>((ida sat.g)))
    (expect-eq !>(0) !>((num :(weld caz.a caz.b caz.c caz.d caz.f caz.g) %ruin)))
    (expect-eq !>(0) !>((num :(weld caz.a caz.b caz.c caz.d caz.f caz.g) %verdict)))
    ::  control: the same post by the author, valid and unedited, wins
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz:(act-run e sa0 [%add te] (wor se)))))
  ==
++  test-fork-another-signing-key-is-another-comet
  ::  two %spawn replies to one root with DIFFERENT signing keys are two
  ::  names, not a fork: both are held, neither replaces the other
  =/  w2   (who-of 2 root0)
  =/  p2   (pas-of 2 root0 7 te)
  =/  s2   (evt te root0 42 %spawn 2 7 ~ 0)
  =/  wor  (world ~[ra sa s2])
  =/  e  en0(lyfe (lyf 1), ryft (lyf 0))
  =/  a  (writ-run e sa0 w2 p2 wor)
  =/  b  (act-run e sa0 [%add te] wor)
  ;:  weld
    (expect-eq !>(|) !>(=(wa w2)))
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz.a)))
    (expect-eq !>(`(list verdict)`~[[%x w2 `(pon 0 1 p2)]]) !>((verdicts caz.a)))
    (expect-eq !>([2 (ida sa0)]) !>([~(wyt by ids.sat.a) (ida sat.a)]))
    (expect-eq !>([p2 `(list @ud)`~[te] ~]) !>([pas.proof chain.proof rival]:(~(got by ids.sat.a) w2)))
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz.b)))
    (expect-eq !>(`(list added)`~[[te t0 `&+w2]]) !>(adds.sat.b))
    (expect-eq !>((ida sa0)) !>((ida sat.b)))
    ::  control: the same earlier post with A's signing key is A's fork
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((rv caz:(act-run e sa0 [%add te] wf))))
  ==
++  test-fork-same-ids-other-content-is-never-installed
  ::  the pinned ids with another key in the tip: X served other content at
  ::  an id.  not a fork, and never installed
  =/  sl=state-1
    =/  i  (ida sa0)
    sa0(ids (my ~[[wa i(status %stale)]]))
  =/  odd  (world ~[ra (evt ta root0 42 %spawn 1 8 ~ 0)])
  =/  a  (act-run en0 sl [%add ta] odd)
  ;:  weld
    (expect-eq !>(`(list @tas)`~) !>((rv caz.a)))
    (expect-eq !>(`(list added)`~[[ta t0 `|+%conflict]]) !>(adds.sat.a))
    (expect-eq !>([pa %stale ~]) !>([pas.proof status rival]:(ida sat.a)))
    ::  control: the content we pinned brings the record back
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((rv caz:(act-run en0 sl [%add ta] w1))))
  ==
++  test-v9-unregistered
  =/  a  (writ-run en0(reg |) st0 wa pa w1)
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%fetch %wait %rest %fetch %wait %rest %anex]) !>((tags caz.a)))
    (expect-eq !>([~ ~]) !>([ids.sat.a cold.sat.a]))
    (expect-eq !>(&) !>(=(anex-card (rear caz.a))))
    ::  control
    (expect-eq !>([& |]) !>([(has caz:(writ-run en0 st0 wa pa w1) %verdict) (has caz:(writ-run en0 st0 wa pa w1) %anex)]))
  ==
++  test-v10-ruin-before-verdict
  =/  e  en0(lyfe (lyf 1), ryft (lyf 0))
  =/  a  (act-run e st0 [%add tb] w2)
  =/  b  (writ-run e st0 wa pb w2)
  =/  c  (act-run en0(lyfe (lyf 1), ryft (lyf 1)) st0 [%add tb] w2)
  =/  d  (act-run en0 st0 [%add tb] w2)
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%ruin %verdict]) !>((skim (tags caz.a) |=(t=@tas ?=(?(%ruin %verdict) t)))))
    (expect-eq !>(&) !>((lien caz.a |=(c=card =(c (ruin-card wa))))))
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((skim (tags caz.b) |=(t=@tas ?=(?(%ruin %verdict) t)))))
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((skim (tags caz.c) |=(t=@tas ?=(?(%ruin %verdict) t)))))
    (expect-eq !>(`(list @tas)`~[%verdict]) !>((skim (tags caz.d) |=(t=@tas ?=(?(%ruin %verdict) t)))))
    (expect-eq !>(`(list verdict)`~[[%x wa `[1 2 (my ~[[2 [2 pb]]]) ~ ~]]]) !>((verdicts caz.a)))
  ==
::
::  --- limits
::
++  test-cold-is-per-tip
  =/  a  (writ-run en0 st0 wa pa (world ~[ra sa(text 'x')]))
  =/  b  (writ-run en0(now (add t0 ~m3)) sat.a wa pa (world ~[ra sa(text 'x')]))
  =/  un  (do-take en0 sat:(do-exp en0 sat:(do-exp en0 sat:(do-writ en0 st0 wa pa) 1 ta 1) 1 ta 2) 1 ta 3 [%retry %transport])
  ;:  weld
    (expect-eq !>(`(unit @tas)`[~ %cold]) !>((~(admit xc [en0 sat.a]) [%ship wa pa] %packet)))
    ::  a claim with another tip is admitted
    (expect-eq !>(`(unit @tas)`~) !>((~(admit xc [en0 sat.a]) [%ship wa pb] %packet)))
    ::  the operator is not held back by it, and neither is time
    (expect-eq !>(`(unit @tas)`~) !>((~(admit xc [en0 sat.a]) [%ship wa pa] %manual)))
    (expect-eq !>(`(unit @tas)`~) !>((~(admit xc [en0(now (add t0 ~m2)) sat.a]) [%ship wa pa] %packet)))
    (expect-eq !>(`(unit chill)`[~ (add t0 ~m7) 2 %text ta]) !>((~(get by cold.sat.b) wa)))
    (expect-eq !>([~ ~]) !>([cold.sat.un jobs.sat.un]))
  ==
++  test-cold-cap
  ::  a full negative cache takes no new entry; expired ones make room
  =/  fill
    |=  until=@da
    ^-  (map @p chill)
    %-  ~(gas by *(map @p chill))
    (turn (gulf 1 max-cold) |=(n=@ [`@p`(add (bex 100) n) `chill`[until 1 %gone n]]))
  =/  bad  (world ~[ra sa(text 'x')])
  =/  a  (writ-run en0 st0(cold (fill (add t0 ~h1))) wa pa bad)
  =/  b  (writ-run en0 st0(cold (fill t0)) wa pa bad)
  ;:  weld
    (expect-eq !>([max-cold |]) !>([~(wyt by cold.sat.a) (~(has by cold.sat.a) wa)]))
    (expect-eq !>([1 &]) !>([~(wyt by cold.sat.b) (~(has by cold.sat.b) wa)]))
  ==
++  test-packet-floor
  =/  low  st0(bucket [20 t0])
  =/  a  (do-writ en0 low wa pa)
  =/  b  (do-writ en0 st0(bucket [21 t0]) wa pa)
  =/  c  (do-act en0 low [%add ta])
  ::  a running packet job goes on at 1 token, and dies %busy at 0
  =/  mid  sat.b
  =/  d  (do-take en0 mid(bucket [1 t0]) 1 ta 1 [%post sa])
  =/  f  (do-take en0 mid(bucket [0 t0]) 1 ta 1 [%post sa])
  ;:  weld
    (expect-eq !>([~ ~ ~ ~]) !>([caz.a jobs.sat.a queue.sat.a cold.sat.a]))
    (expect-eq !>(`(list @tas)`~[%fetch %wait]) !>((tags caz.b)))
    (expect-eq !>(20) !>(tokens.bucket.sat.b))
    (expect-eq !>(`(list @tas)`~[%fetch %wait]) !>((tags caz.c)))
    (expect-eq !>(`(list @tas)`~[%rest %fetch %wait]) !>((tags caz.d)))
    (expect-eq !>(0) !>(tokens.bucket.sat.d))
    (expect-eq !>(`(list @tas)`~[%rest]) !>((tags caz.f)))
    (expect-eq !>([~ ~]) !>([jobs.sat.f cold.sat.f]))
  ==
++  test-refill-keeps-the-fraction
  =/  ds  (div ~s1 10)
  =/  a  (do-writ en0 st0 wa pa)
  =/  b  (do-take en0(now (add t0 (mul 9 ds))) sat.a 1 ta 1 [%retry %transport])
  =/  c  (do-take en0(now (add t0 (mul 11 ds))) sat.b 1 ta 2 [%retry %transport])
  ;:  weld
    (expect-eq !>([59 t0]) !>(bucket.sat.a))
    (expect-eq !>([58 t0]) !>(bucket.sat.b))
    (expect-eq !>([58 (add t0 ~s1)]) !>(bucket.sat.c))
    (expect-eq !>([60 (add t0 ~d1)]) !>(~(refill xc [en0(now (add t0 ~d1)) sat.c])))
  ==
++  test-queue-limits
  =/  ent  |=(src=source `[=subject =source]`[[%tip 7] src])
  =/  full=state-1  st0(queue (weld (reap 32 (ent %packet)) (reap 31 (ent %manual))))
  ;:  weld
    (expect-eq !>(`(unit @tas)`[~ %queue-full]) !>((~(admit xc [en0 full]) [%ship wa pa] %packet)))
    (expect-eq !>(`(unit @tas)`~) !>((~(admit xc [en0 full]) [%tip 9] %manual)))
    (expect-eq !>(`(unit @tas)`[~ %queue-full]) !>((~(admit xc [en0 full(queue [(ent %manual) queue.full])]) [%tip 9] %manual)))
    (expect-eq !>(`(unit @tas)`~) !>((~(admit xc [en0 st0(queue (reap 31 (ent %packet)))]) [%ship wa pa] %packet)))
    (expect-eq !>(`(unit @tas)`[~ %bad-id]) !>((~(admit xc [en0 st0]) [%tip 0] %manual)))
    (expect-eq !>(`(unit @tas)`[~ %bad-id]) !>((~(admit xc [en0 st0]) [%tip (bex 63)] %manual)))
    (expect-eq !>(`(unit @tas)`[~ %not-comet]) !>((~(admit xc [en0 st0]) [%ship ~zod pa] %packet)))
    (expect-eq !>(`(unit @tas)`[~ %name]) !>((~(admit xc [en0 st0]) [%ship (who-of 2 root0) pa] %packet)))
    (expect-eq !>(`(unit @tas)`[~ %pass]) !>((~(admit xc [en0 st0]) [%ship wa 5] %packet)))
  ==
++  test-job-limits
  ::  four jobs at once, two of them from packets; the rest wait in order
  =/  w  |=(n=@ (who-of n root0))
  =/  p  |=(n=@ (pas-of n root0 1 (add root0 n)))
  =/  a  (do-writ en0 st0 (w 1) (p 1))
  =/  b  (do-writ en0 sat.a (w 2) (p 2))
  =/  c  (do-writ en0 sat.b (w 3) (p 3))
  =/  d  (do-act en0 sat.c [%add 71])
  =/  f  (do-act en0 sat.d [%add 72])
  =/  g  (do-act en0 sat.f [%add 73])
  ::  job 1 ends: the queued packet job starts, the manual one still waits
  =/  h  (do-take en0 sat.g 1 (add root0 1) 1 [%gone %not-found])
  ;:  weld
    (expect-eq !>([2 1 ~]) !>([~(wyt by jobs.sat.c) (lent queue.sat.c) caz.c]))
    (expect-eq !>([4 2]) !>([~(wyt by jobs.sat.g) (lent queue.sat.g)]))
    (expect-eq !>(~) !>(caz.g))
    (expect-eq !>(`(list @ud)`~[(add root0 3)]) !>((pids caz.h)))
    (expect-eq !>([4 1]) !>([~(wyt by jobs.sat.h) (lent queue.sat.h)]))
  ==
++  test-table-room
  ::  four names of X author 42 are held: a fifth from a packet is refused
  =/  four=state-1
    =/  m  (fakes 4 %verified %packet)
    st0(ids (~(run by m) |=(i=ident i(author.proof 42))))
  =/  a  (writ-run en0 four wa pa w1)
  =/  b  (act-run en0 four [%add ta] w1)
  ::  the packet share is full of verified records: nothing is evicted
  =/  full=state-1  st0(ids (fakes max-packet-ids %verified %packet))
  =/  c  (writ-run en0 full wa pa w1)
  =/  d  (act-run en0 full [%add ta] w1)
  ::  one of them is stale: that one goes
  =/  old  `@p`(add (bex 100) 7)
  =/  f  (writ-run en0 full(ids (~(put by ids.full) old (fake old 1.007 %stale %packet t0))) wa pa w1)
  ;:  weld
    (expect-eq !>([| 4 ~]) !>([(has caz.a %verdict) ~(wyt by ids.sat.a) cold.sat.a]))
    (expect-eq !>([& 5]) !>([(has caz.b %verdict) ~(wyt by ids.sat.b)]))
    (expect-eq !>([| max-packet-ids ~]) !>([(has caz.c %verdict) ~(wyt by ids.sat.c) cold.sat.c]))
    (expect-eq !>([& +(max-packet-ids)]) !>([(has caz.d %verdict) ~(wyt by ids.sat.d)]))
    (expect-eq !>([& max-packet-ids | &]) !>([(has caz.f %verdict) ~(wyt by ids.sat.f) (~(has by ids.sat.f) old) (~(has by ids.sat.f) wa)]))
    (expect-eq !>(0) !>((num :(weld caz.a caz.c caz.f) %stale)))
  ==
++  test-due-and-until
  =/  jit  (mul ~s1 (mod (mug wa) 3.600))
  =/  soon  (ms-of (add t0 ~m10))
  =/  a  (writ-run en0 st0 wa pa (world ~[ra(until soon) sa]))
  =/  b  (writ-run en0 st0 wa pa (world ~[ra sa(until (ms-of (sub t0 ~m10)))]))
  =/  c  (writ-run en0 st0 wa pa (world ~[ra sa(until (ms-of (add t0 ~d30)))]))
  ;:  weld
    (expect-eq !>(`@da`(add t0 ~m12)) !>(due:(ida sat.a)))
    (expect-eq !>(soon) !>(until:proof:(ida sat.a)))
    (expect-eq !>(`@da`:(add t0 ~d1 jit)) !>(due:(ida sat.b)))
    (expect-eq !>(`@da`:(add t0 ~d1 jit)) !>(due:(ida sat.c)))
    (expect-eq !>(`@da`:(add t0 ~d1 jit)) !>(due:(ida sa0)))
    (expect-eq !>(`(unit @da)`[~ (add t0 ~m12)]) !>(tick.sat.a))
  ==
++  test-sweep-and-tick
  =/  e  en0(lyfe (lyf 1))
  =/  due  due:(ida sa0)
  =/  a  (do-sweep e(now (add t0 ~h1)) sa0)
  =/  b  (do-sweep e(now due) sa0)
  =/  c  (run e(now due) sat.b w1)
  ::  a forgotten record is not refreshed
  =/  gon  (do-act e sa0 [%forget wa])
  =/  d  (do-sweep e(now due) sat.gon)
  ;:  weld
    (expect-eq !>(`(unit @da)`[~ due]) !>(tick.sa0))
    (expect-eq !>(~) !>(jobs.sat.a))
    (expect-eq !>(`(list @tas)`~[%tick]) !>((turn caz.a tag-of)))
    (expect-eq !>(`(list @ud)`~[ta]) !>((pids caz.b)))
    (expect-eq !>(%refresh) !>(source:(snag 0 ~(val by jobs.sat.b))))
    (expect-eq !>([%packet due]) !>([source checked]:(ida sat.c)))
    (expect-eq !>(0) !>((num caz.c %verdict)))
    (expect-eq !>(`(list @tas)`~[%stale %untick]) !>((turn caz.gon tag-of)))
    (expect-eq !>([%forgot ~]) !>([status:(ida sat.gon) tick.sat.gon]))
    (expect-eq !>([~ ~]) !>([caz.d jobs.sat.d]))
  ==
++  test-operator-actions
  =/  s  st0
  =/  i=@ud  0
  =/  many
    |-  ^-  state-1
    ?:  =(i 40)  s
    $(i +(i), s sat:(do-act en0 s [%add 0]))
  =/  blk=state-1  st0(block (~(gas in *(set @p)) (turn (gulf 1 max-block) |=(n=@ `@p`n))))
  =/  a  (do-act en0 sa0 [%block wa])
  =/  b  (do-act en0 sat:(do-writ en0 st0 wa pa) [%forget wa])
  =/  tm  (do-act en0 sa0 [%api-base 'http://127.0.0.1:8787'])
  ;:  weld
    (expect-eq !>(max-adds) !>((lent adds.many)))
    (expect-eq !>(`(unit (each @p @tas))`[~ |+%bad-id]) !>(res:(snag 0 adds.many)))
    (expect-eq !>(max-block) !>(~(wyt in block:sat:(do-act en0 blk [%block wa]))))
    (expect-eq !>([& %forgot]) !>([(~(has in block.sat.a) wa) status:(ida sat.a)]))
    (expect-eq !>(1) !>((num caz.a %stale)))
    (expect-eq !>(`(list @tas)`~[%cancel %rest]) !>((tags caz.b)))
    (expect-eq !>(~) !>(jobs.sat.b))
    (expect-eq !>(~h1) !>(refresh:sat:(do-act en0 st0 [%refresh 5])))
    (expect-eq !>(~d7) !>(refresh:sat:(do-act en0 st0 [%refresh 99.999.999])))
    (expect-eq !>(~h2) !>(refresh:sat:(do-act en0 st0 [%refresh 7.200])))
    (expect-eq !>([~ sa0]) !>((do-act en0 sa0 [%api-base 'https://evil.example'])))
    (expect-eq !>([~ sa0]) !>((do-act en0 sa0 [%api-base 'http://127.0.0.1.evil.example:80'])))
    (expect-eq !>(['http://127.0.0.1:8787' ~ ~ ~]) !>([base ids cold tick]:sat.tm))
    (expect-eq !>(`(list @tas)`~[%stale %untick]) !>((turn caz.tm tag-of)))
    (expect-eq !>('http://localhost:1') !>(base:sat:(do-act en0 sat.tm [%api-base 'http://localhost:1'])))
  ==
++  test-loopback-fief-needs-test-mode
  =/  fef=(unit [@if @ud])  `[.127.0.0.1 31.337]
  =/  wor  (world ~[ra (evt ta root0 42 %spawn 1 1 fef 0)])
  =/  a  (writ-run en0 st0 wa pa wor)
  =/  b  (writ-run en0 st0(base 'http://127.0.0.1:8787') wa pa wor)
  ;:  weld
    (expect-eq !>(`%fief) !>((bind (~(get by cold.sat.a) wa) |=(c=chill why.c))))
    (expect-eq !>(1) !>((num caz.b %verdict)))
  ==
--
