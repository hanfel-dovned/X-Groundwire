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
++  en0    `env`[t0 ~zod `@uvJ`0xbeef & nyf none none]
++  st0    `state-0`[%0 1 ~ ~ ~ ~ ~ ~ [60 t0] 0 ~ ~ ~ 0v0 ~d1 | '']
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
++  rot
  |=  [id=@ud aut=@ud]
  ^-  post
  [id aut 'alice' 'Alice' 'gm Groundwire' ~ | 1 0 '']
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
++  sa   (evt ta root0 42 %spawn 1 1 ~ 0)       ::  settled tip
++  sr   (evt ta root0 42 %spawn 1 1 ~ 1)       ::  the same post with a reply
++  ba   (evt tb ta 42 %breach 1 2 ~ 0)
++  w1   (world ~[ra sa])
++  w1r  (world ~[ra sr])
++  w2   (world ~[ra sr ba])
++  lyf  |=(n=@ud |=(w=@p `(unit @ud)`?:(=(w wa) `n ~)))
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
  |=  [caz=(list card) sat=state-0]
  ^-  [caz=(list card) sat=state-0]
  ?>  (levy ~(val by jobs.sat) |=(j=job ?=(^ out.j)))
  ?>  (levy caz card-ok)
  [caz sat]
::  steps
::
++  do-writ   |=([e=env s=state-0 who=@p pas=@] (ok (~(writ xc [e s]) who pas)))
++  do-act    |=([e=env s=state-0 a=action] (ok (~(act xc [e s]) a)))
++  do-sweep  |=([e=env s=state-0] (ok ~(sweep xc [e s])))
++  do-enq
  |=  [e=env s=state-0 sub=subject src=source acc=?]
  (ok (~(enqueue xc [e s]) sub src acc))
++  do-take
  |=  [e=env s=state-0 jid=@ud pid=@ud try=@ud fet=fetched]
  (ok (~(take xc [e s]) jid pid try fet))
++  do-exp
  |=  [e=env s=state-0 jid=@ud pid=@ud try=@ud]
  (ok (~(expire xc [e s]) jid pid try))
::  +run: answer every fetch in flight from .wor (a missing id is a 404)
::  until no job is left
::
++  run
  |=  [e=env s=state-0 wor=(map @ud fetched)]
  ^-  [caz=(list card) sat=state-0]
  =|  caz=(list card)
  =/  n=@ud  0
  |-  ^-  [caz=(list card) sat=state-0]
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
  |=  [e=env s=state-0 who=@p pas=@ wor=(map @ud fetched)]
  ^-  [caz=(list card) sat=state-0]
  =/  a  (do-writ e s who pas)
  =/  b  (run e sat.a wor)
  [(weld caz.a caz.b) sat.b]
++  act-run
  |=  [e=env s=state-0 a=action wor=(map @ud fetched)]
  ^-  [caz=(list card) sat=state-0]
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
  :*  `proof`[who 0 '.t' *point aut '' '' 1 2 ~[2] 0 0]
      sta  src  |  |  |  at  at  (add at ~d1)  0  ~  ~  ~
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
++  ida  |=(s=state-0 (~(got by ids.s) wa))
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
    (expect-eq !>([%verified %packet & | |]) !>([status source attested accepted loose]:i))
    (expect-eq !>([pa ta root0 42 `(list @ud)`~[ta]]) !>([pas tip root author chain]:proof.i))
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
  =/  m  (do-act en0 st0 [%add ta |])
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
  =/  c  (act-run en0 st0 [%add ta |] (my ~[[ta `fetched`[%junk %empty-object]] [20 `fetched`[%post cny]]]))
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
  =/  b  (act-run en0 st0 [%add ta |] ~)
  =/  c  (act-run en0 st0 [%add ta |] w1)
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%fetch %wait %rest]) !>((tags caz.a)))
    (expect-eq !>(`(unit chill)`[~ (add t0 ~m2) 1 %gone ta]) !>((~(get by cold.sat.a) wa)))
    (expect-eq !>(~) !>(ids.sat.a))
    (expect-eq !>(`(list @ud)`~[ta]) !>((pids caz.b)))
    (expect-eq !>(`(list added)`~[[ta t0 `|+%gone]]) !>(adds.sat.b))
    ::  control: add-by-URL of a live chain
    (expect-eq !>(`(list added)`~[[ta t0 `&+wa]]) !>(adds.sat.c))
    (expect-eq !>(`(list verdict)`~[[%x wa `[0 1 (my ~[[1 [2 pa]]]) ~ ~]]]) !>((verdicts caz.c)))
    (expect-eq !>([%verified %manual | | |]) !>([status source attested accepted loose]:(ida sat.c)))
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
    |-  ^-  [n=@ud sat=state-0]
    ?:  =(i 5)  [0 s]
    =/  r  (writ-run en0 s wa pa jun)
    =/  x  $(i +(i), s sat.r)
    [(add n.x (lent (pids caz.r))) sat.x]
  ::  five operator jobs whose canary fails: it opens
  =/  s  st0
  =/  i=@ud  0
  =/  op
    |-  ^-  state-0
    ?:  =(i 5)  s
    $(i +(i), s sat:(act-run en0 s [%add ta |] jun))
  =/  four  sat:(act-run en0 st0(bad 3) [%add ta |] jun)
  ::  a record that is one observation short of a stale notice
  =/  ripe=state-0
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
  =/  a  (do-enq e st0 [%ship wa pa] %own |)
  =/  b  (run e sat.a w1)
  =/  c  (run e sat.a (world ~[ra sa(text 'x')]))
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%rest %fetch %wait %rest]) !>((tags caz.b)))
    (expect-eq !>([%verified %own ~]) !>([status:(ida sat.b) source:(ida sat.b) mine.sat.b]))
    (expect-eq !>([~ `(unit @tas)`[~ %text]]) !>([ids.sat.c mine.sat.c]))
    (expect-eq !>(`(unit @tas)`[~ %ours]) !>((~(admit xc [e st0]) [%ship wa pa] %packet)))
    ::  control: the same chain for a ship that is not us
    (expect-eq !>(&) !>((has caz:(writ-run en0 st0 wa pa w1) %verdict)))
  ==
++  test-v2-blocked
  =/  s  sat:(do-act en0 st0 [%block wa])
  =/  a  (act-run en0 s [%add ta |] w1)
  ;:  weld
    (expect-eq !>(`(unit @tas)`[~ %blocked]) !>((~(admit xc [en0 s]) [%ship wa pa] %packet)))
    (expect-eq !>(|) !>((has caz.a %verdict)))
    (expect-eq !>(`(list added)`~[[ta t0 `|+%blocked]]) !>(adds.sat.a))
    (expect-eq !>(&) !>((has caz:(act-run en0 sat:(do-act en0 s [%unblock wa]) [%add ta |] w1) %verdict)))
  ==
++  test-v3-regress
  =/  a  (writ-run en0(lyfe (lyf 5)) st0 wa pa w1)
  =/  b  (writ-run en0(ryft (lyf 1)) st0 wa pa w1)
  ::  the record is a floor too: life 2 is held, life 1 comes by URL
  =/  two  sat:(writ-run en0 st0 wa pb w2)
  =/  c  (act-run en0 two [%add ta |] w1r)
  ;:  weld
    (expect-eq !>([| ~]) !>([(has caz.a %verdict) ids.sat.a]))
    (expect-eq !>(`%regress) !>((bind (~(get by cold.sat.a) wa) |=(c=chill why.c))))
    (expect-eq !>([| ~]) !>([(has caz.b %verdict) ids.sat.b]))
    (expect-eq !>([2 1]) !>([life rift]:point:proof:(ida two)))
    (expect-eq !>(|) !>((has caz.c %verdict)))
    (expect-eq !>(`(list added)`~[[ta t0 `|+%regress]]) !>(adds.sat.c))
    (expect-eq !>(pb) !>(pas:proof:(ida sat.c)))
    ::  a replayed old attestation is dropped before any fetch
    (expect-eq !>(`(unit @tas)`[~ %old]) !>((~(admit xc [en0 two]) [%ship wa pa] %packet)))
  ==
++  test-v4-conflict
  =/  t2  (add root0 112)
  =/  p2  (pas-of 1 root0 9 t2)
  =/  a  (writ-run en0 sa0 wa p2 (world ~[ra (evt t2 root0 42 %spawn 1 9 ~ 0)]))
  ;:  weld
    (expect-eq !>(|) !>((has caz.a %verdict)))
    (expect-eq !>([pa `(unit @ud)`[~ t2] %verified]) !>([pas.proof rival status]:(ida sat.a)))
    (expect-eq !>(`%conflict) !>((bind (~(get by cold.sat.a) wa) |=(c=chill why.c))))
    ::  control: on a fresh verifier that chain is as good as the other
    (expect-eq !>(&) !>((has caz:(writ-run en0 st0 wa p2 (world ~[ra (evt t2 root0 42 %spawn 1 9 ~ 0)])) %verdict)))
  ==
++  test-v5-no-op
  =/  e  en0(lyfe (lyf 1), now (add t0 ~h3))
  =/  a  (act-run e sa0 [%recheck wa] w1r)
  ::  a record installed by URL, then confirmed by a packet jael forwarded
  =/  man  sat:(act-run en0 st0 [%add ta |] w1)
  =/  b  (do-writ e man wa pa)
  ::  jael lost the point: the same pass is given again
  =/  c  (act-run en0(now (add t0 ~h3)) sa0 [%recheck wa] w1)
  ;:  weld
    (expect-eq !>(`(list @tas)`~[%fetch %wait %rest %fetch %wait %rest]) !>((tags caz.a)))
    (expect-eq !>([%manual (add t0 ~h3) 1 & |]) !>([source checked replies.proof attested loose]:(ida sat.a)))
    (expect-eq !>(|) !>(attested:(ida man)))
    (expect-eq !>(`(unit @tas)`[~ %known]) !>((~(admit xc [e man]) [%ship wa pa] %packet)))
    (expect-eq !>([~ & ~]) !>([caz.b attested:(ida sat.b) jobs.sat.b]))
    (expect-eq !>(1) !>((num caz.c %verdict)))
  ==
++  test-v8-strict-off
  ::  the state +on-init makes: an unsettled tip verifies, flagged .loose
  =/  a  (writ-run en0 st0 wa pa w1r)
  =/  b  (act-run en0 st0 [%add ta |] w1r)
  =/  c  (act-run en0 st0 [%add ta &] w1r)
  =/  set  (writ-run en0 st0 wa pa w1)
  ::  refresh: 0 replies does not clear .loose; replies do not set it
  =/  e  en0(lyfe (lyf 1), now (add t0 ~d2))
  =/  d  (run e sat:(do-sweep e sat.a) w1)
  =/  f  (run e sat:(do-sweep e sat.set) w1r)
  ::  the operator's accept
  =/  g  (do-act en0 sat.a [%accept wa])
  =/  h  (do-act en0 sat.set [%accept wa])
  ::  a life increase over a loose record is judged afresh
  =/  k  (writ-run en0 sat.a wa pb w2)
  =/  l  (writ-run en0 sat.a wa pb (world ~[ra sr ba(replies 3)]))
  ;:  weld
    (expect-eq !>((verdicts caz.set)) !>((verdicts caz.a)))
    (expect-eq !>(1) !>((lent (verdicts caz.a))))
    (expect-eq !>([& | 1 ~]) !>([loose:(ida sat.a) accepted:(ida sat.a) replies:proof:(ida sat.a) cold.sat.a]))
    (expect-eq !>((verdicts caz.set)) !>((verdicts caz.b)))
    (expect-eq !>([& | %manual]) !>([loose accepted source]:(ida sat.b)))
    (expect-eq !>([| &]) !>([loose accepted]:(ida sat.c)))
    (expect-eq !>([| |]) !>([loose accepted]:(ida sat.set)))
    (expect-eq !>([& | 0 (add t0 ~d2) %packet]) !>([loose accepted replies.proof checked source]:(ida sat.d)))
    (expect-eq !>([| | 1]) !>([loose accepted replies.proof]:(ida sat.f)))
    (expect-eq !>(0) !>((num (weld caz.d caz.f) %verdict)))
    (expect-eq !>([~ | &]) !>([caz.g loose:(ida sat.g) accepted:(ida sat.g)]))
    (expect-eq !>([~ sat.set]) !>([caz.h sat.h]))
    (expect-eq !>([2 | |]) !>([life.point.proof loose accepted]:(ida sat.k)))
    (expect-eq !>([2 & |]) !>([life.point.proof loose accepted]:(ida sat.l)))
    (expect-eq !>(1) !>((num caz.l %verdict)))
  ==
++  test-v8-strict-on
  =/  on  st0(strict &)
  =/  a  (writ-run en0 on wa pa w1r)
  =/  b  (act-run en0 on [%add ta |] w1r)
  =/  c  (act-run en0 on [%add ta &] w1r)
  ::  the setting itself changes no record and gives no card
  =/  d  (do-act en0 sa0 [%strict &])
  ::  a %stale loose record with replies is not covered by the pinned pass
  =/  lo  sat:(writ-run en0 st0 wa pa w1r)
  =/  sl=state-0
    =/  i  (ida lo)
    lo(strict &, ids (my ~[[wa i(status %stale)]]))
  =/  f  (act-run en0 sl [%recheck wa] w1r)
  ;:  weld
    (expect-eq !>([| ~]) !>([(has caz.a %verdict) ids.sat.a]))
    (expect-eq !>(`(unit chill)`[~ (add t0 ~m2) 1 %unsettled ta]) !>((~(get by cold.sat.a) wa)))
    (expect-eq !>([| ~]) !>([(has caz.b %verdict) ids.sat.b]))
    (expect-eq !>(`(list added)`~[[ta t0 `|+%unsettled]]) !>(adds.sat.b))
    (expect-eq !>(1) !>((num caz.c %verdict)))
    (expect-eq !>([| &]) !>([loose accepted]:(ida sat.c)))
    (expect-eq !>([~ sa0(strict &)]) !>([caz.d sat.d]))
    (expect-eq !>([| %stale `%unsettled]) !>([(has caz.f %verdict) status:(ida sat.f) why:(ida sat.f)]))
    ::  control: strict on, settled tip
    (expect-eq !>(1) !>((num caz:(writ-run en0 on wa pa w1) %verdict)))
  ==
++  test-v8-pinned-pass-of-a-stale-record
  ::  settled when first verified; a stranger's reply must not keep it out
  =/  sl=state-0
    =/  i  (ida sa0)
    sa0(ids (my ~[[wa i(status %stale)]]))
  =/  a  (act-run en0 sl [%recheck wa] w1r)
  =/  b  (act-run en0 sl(strict &) [%recheck wa] w1r)
  ;:  weld
    (expect-eq !>([1 %verified | |]) !>([(num caz.a %verdict) status:(ida sat.a) loose:(ida sat.a) accepted:(ida sat.a)]))
    (expect-eq !>([1 %verified | |]) !>([(num caz.b %verdict) status:(ida sat.b) loose:(ida sat.b) accepted:(ida sat.b)]))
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
  =/  a  (act-run e st0 [%add tb |] w2)
  =/  b  (writ-run e st0 wa pb w2)
  =/  c  (act-run en0(lyfe (lyf 1), ryft (lyf 1)) st0 [%add tb |] w2)
  =/  d  (act-run en0 st0 [%add tb |] w2)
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
  =/  c  (do-act en0 low [%add ta |])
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
  =/  ent  |=(src=source `[=subject =source accept=?]`[[%tip 7] src |])
  =/  full=state-0  st0(queue (weld (reap 32 (ent %packet)) (reap 31 (ent %manual))))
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
  =/  d  (do-act en0 sat.c [%add 71 |])
  =/  f  (do-act en0 sat.d [%add 72 |])
  =/  g  (do-act en0 sat.f [%add 73 |])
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
  =/  four=state-0
    =/  m  (fakes 4 %verified %packet)
    st0(ids (~(run by m) |=(i=ident i(author.proof 42))))
  =/  a  (writ-run en0 four wa pa w1)
  =/  b  (act-run en0 four [%add ta |] w1)
  ::  the packet share is full of verified records: nothing is evicted
  =/  full=state-0  st0(ids (fakes max-packet-ids %verified %packet))
  =/  c  (writ-run en0 full wa pa w1)
  =/  d  (act-run en0 full [%add ta |] w1)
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
    |-  ^-  state-0
    ?:  =(i 40)  s
    $(i +(i), s sat:(do-act en0 s [%add 0 |]))
  =/  blk=state-0  st0(block (~(gas in *(set @p)) (turn (gulf 1 max-block) |=(n=@ `@p`n))))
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
