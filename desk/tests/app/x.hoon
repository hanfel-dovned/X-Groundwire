::  tests/app/x.hoon: the %x agent, driven through lib/test-agent with a
::  mocked Jael.  the identity is the one of vectors.json; the X answers are
::  the fixture files, fed back as Iris responses.
::
/-  *x
/+  *test, *test-agent, *x-codec, *x-post, *x-verify, x-core
/=  x-agent  /app/x
/*  fix-root           %txt  /fix/root/txt
/*  fix-spawn          %txt  /fix/spawn/txt
/*  fix-spawn-replied  %txt  /fix/spawn-replied/txt
/*  fix-spawn-early    %txt  /fix/spawn-early/txt
/*  fix-canary         %txt  /fix/canary/txt
=>
|%
::  ford searches each star-imported library's whole context before the next
::  import, so a bare `card` would be arvo's (cask) (found through *x-verify),
::  not gall's.  pin it here
::
+$  card  card:agent:gall
++  who   ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
++  root  2.000.000.000.000.000.000
++  tip   2.000.000.000.000.000.111
++  pas
  ^-  @
  0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.
    02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.
    0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
::  the other branch of a fork (vectors.json `identity.fork`): an EARLIER
::  %spawn reply to the same root with the same signing key
::
++  tip-early  2.000.000.000.000.000.055
++  pas-early
  ^-  @
  0xde0.b6b3.a764.001b.ef05.b59d.3b20.0003.b037.8e19.8075.e888.e4ff.b6df.316a.
    e313.8905.1e74.536d.5f30.f9a7.f66c.eb07.b731.c479.9e2a.da7b.0e22.f924.bfd3.
    0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
++  nym
  ^-  @t
  %-  crip
  ;:  weld
    ".resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates"
    ".receipt.transcend.routine"
  ==
++  born   '2026-11-30T10:05:23.000Z'            ::  created_at of the fixtures
++  guest  ~sampel-palnet
::  +fake-jael: a mocked jael.  .lyf and .ryf answer /lyfe and /ryft for every
::  ship; /life and /deed answer for a comet that boots with .pas
::
++  fake-jael
  |=  [lyf=(unit @ud) ryf=(unit @ud)]
  |=  p=path
  ^-  (unit vase)
  ?+  p  ~
    [%j @ %lyfe @ @ ~]    `!>(lyf)
    [%j @ %ryft @ @ ~]    `!>(ryf)
    [%j @ %life @ @ ~]    `!>(`@ud`1)
    [%j @ %deed @ @ @ ~]  `!>(`[life=@ud pass=@ (unit @ux)]`[1 pas ~])
    [%j @ %fief @ ~]      `!>(`(map @p fief)`~)
  ==
::  +fake-jael-held: the same jael, holding a fief for .who (SPEC 6.4)
::
++  held  `fief`[%if .203.0.113.7 31.337]
++  fake-jael-held
  |=  [lyf=(unit @ud) ryf=(unit @ud)]
  |=  p=path
  ^-  (unit vase)
  ?:  ?=([%j @ %fief @ ~] p)  `!>(`(map @p fief)`(my ~[[who held]]))
  ((fake-jael lyf ryf) p)
++  set-sap  |=(p=path (jab-bowl |=(b=bowl b(sap p))))
++  connect  `card`[%pass /eyre/connect %arvo %e %connect [~ /apps/x] %x]
::  +setup: a fresh agent on ~zod with jael watching /writs
::
++  setup
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  (set-scry-gate (fake-jael `1 `0))
  ;<  caz=(list card)  bind:m  (do-init %x x-agent)
  ;<  ~                bind:m  (set-sap /jael)
  ;<  cuz=(list card)  bind:m  (do-watch /writs)
  (set-sap /)
++  get-state
  =/  m  (mare ,state-1)
  ^-  form:m
  ;<  sav=vase  bind:m  get-save
  (pure:m !<(state-1 sav))
::  pokes and signs
::
++  writ-typed  !>(`jael-poke`[%jael-writ %x who pas])
++  writ-raw    !>(`*`[%jael-writ %x who pas])
++  writ-early  !>(`*`[%jael-writ %x who pas-early])
++  body        |=(w=wain `@t`(snag 0 w))
++  fw          |=([jid=@ud pid=@ud try=@ud] `wire`(wir:x-core %f jid pid try))
++  answer
  |=  [sas=@ud bod=@t]
  ^-  sign-arvo
  :*  %iris  %http-response  %finished  [sas ~]
      ?:(=('' bod) ~ `['application/json' (as-octs:mimes:html bod)])
  ==
::  +verify: a writ from jael for the vector identity, answered from the
::  fixtures.  .spawn is the tip's body
::
++  verify
  |=  spawn=@t
  =/  m  (mare ,(list card))
  ^-  form:m
  ;<  ~                bind:m  (set-sap /jael)
  ;<  caz=(list card)  bind:m  (do-poke %noun writ-raw)
  ;<  ~                bind:m  (set-sap /)
  ;<  cuz=(list card)  bind:m  (do-arvo (fw 1 tip 1) (answer 200 spawn))
  ;<  cyz=(list card)  bind:m  (do-arvo (fw 1 root 1) (answer 200 (body fix-root)))
  (pure:m :(weld caz cuz cyz))
::  +walk-as: job .jid, started by the %noun poke .pok from jael, walks the
::  one-event chain whose tip is .tid
::
++  walk-as
  |=  [jid=@ud pok=vase tid=@ud spawn=@t]
  =/  m  (mare ,(list card))
  ^-  form:m
  ;<  ~                bind:m  (set-sap /jael)
  ;<  caz=(list card)  bind:m  (do-poke %noun pok)
  ;<  ~                bind:m  (set-sap /)
  ;<  cuz=(list card)  bind:m  (do-arvo (fw jid tid 1) (answer 200 spawn))
  ;<  cyz=(list card)  bind:m  (do-arvo (fw jid root 1) (answer 200 (body fix-root)))
  (pure:m :(weld caz cuz cyz))
::  +verify-twin: the same on a FRESH agent (the state so far is dropped)
::
++  verify-twin
  |=  spawn=@t
  =/  m  (mare ,(list card))
  ^-  form:m
  ;<  ~                bind:m  (jab-bowl |=(b=bowl b(sup ~)))
  ;<  ~                bind:m  setup
  (verify spawn)
::  +rv: the cards that reach jael, in order
::
++  rv
  |=  caz=(list card)
  ^-  (list @tas)
  (skim (tags caz) |=(t=@tas ?=(?(%ruin %verdict %stale %anex %anew) t)))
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
    [%pass * %arvo %e %connect *]              %connect
    [%pass * %arvo %j %anex *]                 %anex
    [%pass * %arvo %j %ruin *]                 %ruin
    [%give %fact * %verdict *]                 %verdict
    [%give %fact * %stale-notice *]            %stale
    [%give %fact * %anew-response *]           %anew
    [%give %fact * %http-response-header *]    %head
    [%give %fact * %http-response-data *]      %data
    [%give %kick *]                            %kick
  ==
++  tags  |=(caz=(list card) `(list @tas)`(turn caz tag-of))
++  ex-tags
  |=  [caz=(list card) want=(list @tas)]
  (ex-equal !>((tags caz)) !>(want))
++  verdicts
  |=  caz=(list card)
  ^-  (list verdict)
  %+  murn  caz
  |=  c=card
  ^-  (unit verdict)
  =/  n=*  c
  ?.  ?=([%give %fact * %verdict typ=* dat=*] n)  ~
  `;;(verdict dat.n)
::  http
::
++  req
  |=  [met=method:http url=@t auth=? hed=(list [@t @t]) bod=@t]
  %+  do-poke  %handle-http-request
  !>  ^-  [@ta inbound-request:eyre]
  :*  'e1'  auth  |  [%ipv4 .127.0.0.1]
      met  url  hed
      ?:(=('' bod) ~ `(as-octs:mimes:html bod))
  ==
++  sas-of
  |=  caz=(list card)
  ^-  @ud
  =/  n=*  (snag 0 caz)
  ?>  ?=([%give %fact * %http-response-header typ=* sas=@ hed=*] n)
  sas.n
++  heads-of
  |=  caz=(list card)
  ^-  (list [@t @t])
  =/  n=*  (snag 0 caz)
  ?>  ?=([%give %fact * %http-response-header typ=* sas=@ hed=*] n)
  ;;((list [@t @t]) hed.n)
++  head-of
  |=  [caz=(list card) key=@t]
  ^-  (unit @t)
  =/  l  (skim (heads-of caz) |=([k=@t v=@t] =(k key)))
  ?~(l ~ `+.i.l)
++  json-of
  |=  caz=(list card)
  ^-  json
  =/  n=*  (snag 1 caz)
  ?>  ?=([%give %fact * %http-response-data typ=* dat=*] n)
  (need (de:json:html q:(need ;;((unit octs) dat.n))))
++  key-of
  |=  [jon=json key=@t]
  ^-  (unit json)
  ?.  ?=([%o *] jon)  ~
  (~(get by p.jon) key)
++  is-num  |=(j=(unit json) ?=([~ %n *] j))
++  err-of  |=(caz=(list card) (key-of (json-of caz) 'err'))
++  ex-http
  |=  [caz=(list card) sas=@ud err=@t]
  (ex-equal !>([(sas-of caz) (err-of caz)]) !>([sas `(unit json)`[~ %s err]]))
++  json-hed  `(list [@t @t])`~[['content-type' 'application/json']]
++  with-csrf
  |=  tok=@t
  ^-  (list [@t @t])
  ~[['content-type' 'application/json; charset=utf-8'] ['x-csrf-token' tok]]
++  ship-body  (rap 3 ~['{"ship":"' (scot %p who) '"}'])
--
|%
::
::  --- lifecycle
::
++  test-init-cards-and-state
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  (set-scry-gate (fake-jael `1 `0))
  ;<  caz=(list card)  bind:m  (do-init %x x-agent)
  ;<  ~                bind:m
    (ex-cards caz ~[(ex-card anex-card:x-core) (ex-card connect)])
  ;<  sat=state-1      bind:m  get-state
  ::  every field of the state +on-init writes
  ;<  ~                bind:m
    %+  ex-equal  !>(sat)
    !>  ^-  state-1
    [%1 1 ~ ~ ~ ~ ~ ~ [60 *@da] 0 ~ ~ ~ csrf.sat ~d1 '']
  ;<  reg=(unit (unit cage))  bind:m  (get-peek /x/registered)
  (ex-equal !>(q.q:(need (need reg))) !>(|))
++  test-load-anex-only-when-unregistered
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  (set-scry-gate (fake-jael `1 `0))
  ;<  caz=(list card)  bind:m  (do-init %x x-agent)
  ;<  cuz=(list card)  bind:m  (do-load x-agent ~)
  ;<  ~                bind:m  (ex-tags cuz ~[%connect %anex])
  ;<  ~                bind:m  (set-sap /jael)
  ;<  cyz=(list card)  bind:m  (do-watch /writs)
  ;<  ~                bind:m  (set-sap /)
  ;<  reg=(unit (unit cage))  bind:m  (get-peek /x/registered)
  ;<  ~                bind:m  (ex-equal !>(q.q:(need (need reg))) !>(&))
  ;<  cez=(list card)  bind:m  (do-load x-agent ~)
  (ex-tags cez ~[%connect])
++  test-load-garbage-crashes
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  caz=(list card)  bind:m  (do-poke %noun !>([%refresh 7.200]))
  ;<  ~                bind:m  (ex-fail (do-load x-agent `!>(%garbage)))
  ;<  ~                bind:m  (ex-fail (do-load x-agent `!>([%1 ~])))
  ;<  ~                bind:m  (ex-fail (do-load x-agent `!>([%0 ~])))
  ;<  ~                bind:m  (ex-fail (do-load x-agent `!>([%2 ~])))
  ;<  ~                bind:m  (ex-fail (do-load x-agent `!>(~)))
  ::  a good state under a version tag this code does not know
  ;<  pre=state-1      bind:m  get-state
  ;<  ~                bind:m  (ex-fail (do-load x-agent `!>([%2 +.pre])))
  ::  the running agent keeps its state; it is not the +on-init state
  ;<  sat=state-1      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(refresh.sat) !>(~h2))
  ::  control: its own state loads
  ;<  cuz=(list card)  bind:m  (do-load x-agent ~)
  ;<  sat=state-1      bind:m  get-state
  (ex-equal !>(sat) !>(pre))
::
::  --- state migration (SPEC 7): a state-0 noun, as the first release saved
::      it, is read by +on-load and every field that still exists is kept
::
++  test-load-state-0-migrates
  =/  t   ~2026.12.1
  =/  w2  ~sampel-ticlyr-dozzod-fipnus--binwet-marzod-ridlur-palnet
  =/  w3  `@p`(add (bex 100) 7)
  =/  pt=point  [0 1 (my ~[[1 [2 pas]]]) ~ ~]
  =/  pf=point  [1 3 (my ~[[3 [2 0xabc]]]) `w2 `[%if .203.0.113.7 31.337]]
  =/  po=post   [tip 42 'alice' 'Alice' 'text' `root | 3 1.796.036.723.000 'when']
  ::  the proofs of state 0 have no .created
  =/  p1=proof-0  [who pas nym pt 42 'alice' 'Alice' root tip ~[tip] 0 1.796.036.723.000]
  =/  p2=proof-0  [w2 0xabc '.two' pf 43 'bob' 'Bob <b>' 5 9 ~[7 8 9] 12 0]
  =/  p3=proof-0  [w3 0xdef '.three' pt 44 '' '' 11 12 ~[12] 1 5]
  ::  one record of every kind: accepted, loose, failed, struck, forgotten
  =/  i1=ident-0
    [p1 %verified %packet & | | t (add t ~h1) (add t ~d1) 0 ~ ~ ~]
  =/  i2=ident-0
    :*  p2  %stale  %manual  |  &  |
        (add t ~h2)  (add t ~h7)  (add t ~d2)
        3  `[(add t ~h3) (add t ~h6)]  `77  `%gone
    ==
  =/  i3=ident-0
    [p3 %forgot %refresh & | & (add t ~h4) (add t ~h5) (add t ~d3) 1 `[t t] ~ ~]
  =/  old=state-0
    :*  %0
        9
        %-  my
        :~  [4 `job-0`[[%ship who pas] %packet | ~[po] `[root 2 (add t ~s30)] ~ t]]
            [7 `job-0`[[%tip 99] %manual & ~ `[20 1 (add t ~s9)] `%gone (add t ~s1)]]
        ==
        ~[[[%tip 5] %manual &] [[%ship w2 0xabc] %refresh |] [[%ship w3 0xdef] %packet &]]
        (my ~[[who i1] [w2 i2] [w3 i3]])
        (my ~[[w3 `chill`[(add t ~m2) 2 %unsettled 12]] [~marzod `chill`[(add t ~m4) 1 %conflict 13]]])
        ~[[5 t ~] [6 t `&+who] [7 t `|+%unsettled]]
        (silt ~[~nec ~bud])
        [33 (add t ~s3)]
        3
        `(add t ~h1)
        ~
        `%gone
        0v1a.2b3c4
        ~h5
        &
        'http://127.0.0.1:8787'
    ==
  ::  what it must become.  .checked of a record is now the last time it
  ::  verified: with a failure on the record that is .first; .tried is what
  ::  .checked was
  =/  q1=proof  [who pas nym pt 42 'alice' 'Alice' root tip ~[tip] 0 1.796.036.723.000 '']
  =/  q2=proof  [w2 0xabc '.two' pf 43 'bob' 'Bob <b>' 5 9 ~[7 8 9] 12 0 '']
  =/  q3=proof  [w3 0xdef '.three' pt 44 '' '' 11 12 ~[12] 1 5 '']
  =/  j1=ident
    [q1 %verified %packet & t (add t ~h1) (add t ~h1) (add t ~d1) 0 ~ ~ ~]
  =/  j2=ident
    :*  q2  %stale  %manual  |
        (add t ~h2)  (add t ~h2)  (add t ~h7)  (add t ~d2)
        3  `[(add t ~h3) (add t ~h6)]  `77  `%gone
    ==
  =/  j3=ident
    [q3 %forgot %refresh & (add t ~h4) (add t ~h5) (add t ~h5) (add t ~d3) 1 `[t t] ~ ~]
  =/  new=state-1
    :*  %1
        9
        %-  my
        :~  [4 `job`[[%ship who pas] %packet ~[po] `[root 2 (add t ~s30)] ~ t]]
            [7 `job`[[%tip 99] %manual ~ `[20 1 (add t ~s9)] `%gone (add t ~s1)]]
        ==
        ~[[[%tip 5] %manual] [[%ship w2 0xabc] %refresh] [[%ship w3 0xdef] %packet]]
        (my ~[[who j1] [w2 j2] [w3 j3]])
        ::  a negative-cache entry of the removed rule is not carried over
        (my ~[[~marzod `chill`[(add t ~m4) 1 %conflict 13]]])
        ~[[5 t ~] [6 t `&+who] [7 t `|+%unsettled]]
        (silt ~[~nec ~bud])
        [33 (add t ~s3)]
        3
        `(add t ~h1)
        ~
        `%gone
        0v1a.2b3c4
        ~h5
        'http://127.0.0.1:8787'
    ==
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  (set-scry-gate (fake-jael `1 `0))
  ;<  caz=(list card)  bind:m  (do-init %x x-agent)
  ;<  ~                bind:m  (jab-bowl |=(b=bowl b(now t)))
  ;<  cuz=(list card)  bind:m  (do-load x-agent `!>(old))
  ::  jael is not watching in this harness: the load re-registers, and it
  ::  arms the refresh timer for the records it now holds
  ;<  ~                bind:m  (ex-tags cuz ~[%connect %anex %tick])
  ;<  sat=state-1      bind:m  get-state
  ::  the whole state at once (the timer aside, which the load just armed) ...
  ;<  ~                bind:m  (ex-equal !>(?=(^ tick.sat)) !>(&))
  ;<  ~                bind:m  (ex-equal !>(`state-1`sat(tick ~)) !>(new))
  ::  ... and field by field, so that a failure names what was lost
  ;<  ~                bind:m  (ex-equal !>(next.sat) !>(9))
  ;<  ~                bind:m  (ex-equal !>(jobs.sat) !>(jobs.new))
  ;<  ~                bind:m  (ex-equal !>(queue.sat) !>(queue.new))
  ;<  ~                bind:m  (ex-equal !>((~(got by ids.sat) who)) !>(j1))
  ;<  ~                bind:m  (ex-equal !>((~(got by ids.sat) w2)) !>(j2))
  ;<  ~                bind:m  (ex-equal !>((~(got by ids.sat) w3)) !>(j3))
  ;<  ~                bind:m  (ex-equal !>(~(wyt by ids.sat)) !>(3))
  ;<  ~                bind:m  (ex-equal !>(cold.sat) !>(cold.new))
  ;<  ~                bind:m  (ex-equal !>([~(wyt by cold.old) (~(has by cold.sat) w3)]) !>([2 |]))
  ;<  ~                bind:m  (ex-equal !>(adds.sat) !>(adds.old))
  ;<  ~                bind:m  (ex-equal !>(block.sat) !>(block.old))
  ;<  ~                bind:m  (ex-equal !>(bucket.sat) !>(bucket.old))
  ;<  ~                bind:m  (ex-equal !>(bad.sat) !>(bad.old))
  ;<  ~                bind:m  (ex-equal !>(halt.sat) !>(halt.old))
  ;<  ~                bind:m  (ex-equal !>(mine.sat) !>(mine.old))
  ;<  ~                bind:m  (ex-equal !>(csrf.sat) !>(csrf.old))
  ;<  ~                bind:m  (ex-equal !>(refresh.sat) !>(refresh.old))
  ;<  ~                bind:m  (ex-equal !>(base.sat) !>(base.old))
  ::  the pins and the floors, which are what the migration exists for
  =/  pins  |=(x=(map @p ident) (~(run by x) |=(i=ident [pas tip chain [life rift]:point]:proof.i)))
  =/  pin0  (~(run by ids.old) |=(i=ident-0 [pas tip chain [life rift]:point]:proof.i))
  ;<  ~                bind:m  (ex-equal !>((pins ids.sat)) !>(pin0))
  ::  the migrated state is this version's own: it saves and loads again
  ::  unchanged, and the json the UI reads is built from it
  ;<  cyz=(list card)  bind:m  (do-load x-agent ~)
  ;<  ~                bind:m  (ex-tags cyz ~[%connect %anex])
  ;<  two=state-1      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(two) !>(sat))
  ;<  r=(unit (unit cage))  bind:m  (get-peek /x/peer/(scot %p w2))
  =/  jon  !<(json q:(need (need r)))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'rival')) !>(`(unit json)`[~ %s '77']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'created')) !>(`(unit json)`[~ ~]))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'loose')) !>(`(unit json)`~))
  ::  a job that was in flight goes on: the answer to its fetch is taken
  ;<  cez=(list card)  bind:m  (do-arvo (fw 7 20 1) (answer 200 (body fix-canary)))
  ;<  ~                bind:m  (ex-equal !>((lien (tags cez) |=(t=@tas =(%rest t)))) !>(&))
  ;<  end=state-1      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>((~(has by jobs.end) 7)) !>(|))
  ::  control: the same noun under the wrong version tag does not load
  (ex-fail (do-load x-agent `!>([%1 +.old])))
::
::  --- jael's surface
::
++  test-writ-raw-noun-verifies
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  caz=(list card)  bind:m  (verify (body fix-spawn))
  ;<  ~                bind:m
    (ex-tags caz ~[%fetch %wait %rest %fetch %wait %rest %verdict %tick])
  ;<  ~                bind:m
    %+  ex-equal  !>((verdicts caz))
    !>(`(list verdict)`~[[%x who `[0 1 (my ~[[1 [2 pas]]]) ~ ~]]])
  ;<  sat=state-1      bind:m  get-state
  =/  i  (~(got by ids.sat) who)
  ;<  ~                bind:m  (ex-equal !>([status source attested]:i) !>([%verified %packet &]))
  ::  what the UI shows was kept from the ROOT post
  (ex-equal !>([author handle name created]:proof.i) !>([42 'alice' 'Alice' born]))
++  test-writ-typed-vase
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  ~                bind:m  (set-sap /jael)
  ;<  caz=(list card)  bind:m  (do-poke %noun writ-typed)
  ;<  ~                bind:m  (ex-tags caz ~[%fetch %wait])
  ::  a second writ for the same ship is absorbed
  ;<  cuz=(list card)  bind:m  (do-poke %noun writ-raw)
  (ex-tags cuz ~)
++  test-writ-ignored-unless-from-jael-for-x
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  pre=state-1      bind:m  get-state
  ::  sap is not /jael
  ;<  caz=(list card)  bind:m  (do-poke %noun writ-raw)
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  ~                bind:m  (set-sap /gall/dojo)
  ;<  caz=(list card)  bind:m  (do-poke %noun writ-typed)
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`*`[%jael-anew %x]))
  ;<  ~                bind:m  (ex-tags caz ~)
  ::  another domain, a malformed writ, an unknown tag, an atom
  ;<  ~                bind:m  (set-sap /jael)
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`*`[%jael-writ %gw-btc who pas]))
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`*`[%jael-writ %x [who who] pas]))
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`*`[%jael-what %x who pas]))
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`*`%jael-writ))
  ;<  ~                bind:m  (ex-tags caz ~)
  ::  the operator actions that no longer exist, and the old shape of %add
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`*`[%add 5 |]))
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`*`[%strict &]))
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`*`[%accept who]))
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  now=state-1      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(now) !>(pre))
  ::  a remote poke is a nack
  ;<  ~                bind:m  (set-src ~nec)
  ;<  ~                bind:m  (ex-fail (do-poke %noun writ-raw))
  ;<  ~                bind:m  (ex-fail (do-poke %noun !>([%refresh 7.200])))
  ;<  ~                bind:m  (set-src ~zod)
  ::  control: the same poke from jael starts a job
  ;<  caz=(list card)  bind:m  (do-poke %noun writ-raw)
  (ex-tags caz ~[%fetch %wait])
++  test-writs-watch-is-jael-only
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  (set-scry-gate (fake-jael `1 `0))
  ;<  caz=(list card)  bind:m  (do-init %x x-agent)
  ;<  ~                bind:m  (ex-fail (do-watch /writs))
  ;<  ~                bind:m  (set-sap /gall/dojo)
  ;<  ~                bind:m  (ex-fail (do-watch /writs))
  ;<  ~                bind:m  (set-sap /jael)
  ;<  ~                bind:m  (set-src ~nec)
  ;<  ~                bind:m  (ex-fail (do-watch /writs))
  ;<  ~                bind:m  (set-src ~zod)
  ;<  ~                bind:m  (ex-fail (do-watch /other))
  ;<  caz=(list card)  bind:m  (do-watch /writs)
  (ex-tags caz ~)
++  test-unregistered-gives-anex-not-verdict
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  (set-scry-gate (fake-jael `1 `0))
  ;<  caz=(list card)  bind:m  (do-init %x x-agent)
  ;<  caz=(list card)  bind:m  (verify (body fix-spawn))
  ;<  ~                bind:m
    (ex-tags caz ~[%fetch %wait %rest %fetch %wait %rest %anex])
  ;<  sat=state-1      bind:m  get-state
  (ex-equal !>(ids.sat) !>(*(map @p ident)))
++  test-anew
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ::  not a comet: nothing
  ;<  ~                bind:m  setup
  ;<  ~                bind:m  (set-sap /jael)
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`*`[%jael-anew %x]))
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`jael-poke`[%jael-anew %x]))
  (ex-tags caz ~)
++  test-own-chain
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ::  we are the vector identity: +on-init walks our own chain
  ;<  ~                bind:m  (jab-bowl |=(b=bowl b(our who, src who)))
  ;<  ~                bind:m  (set-scry-gate (fake-jael `1 `0))
  ;<  caz=(list card)  bind:m  (do-init %x x-agent)
  ;<  ~                bind:m  (ex-tags caz ~[%anex %connect %fetch %wait])
  ::  (read through the http GET: a direct +on-peek would scry outside the mock)
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/api/state' & ~ '')
  =/  jon  (need (key-of (json-of caz) 'own'))
  =/  nul  `(unit json)`[~ ~]
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'state')) !>(`(unit json)`[~ %s 'pending']))
  ::  before the first check ends: the name, and the ids our own pass carries
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'ship')) !>(`(unit json)`[~ %s (scot %p who)]))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'nym')) !>(`(unit json)`[~ %s nym]))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'root')) !>(`(unit json)`[~ %s '2000000000000000000']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'tip')) !>(`(unit json)`[~ %s '2000000000000000111']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'handle')) !>(nul))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'checked')) !>(nul))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'events')) !>(nul))
  ;<  cuz=(list card)  bind:m  (do-arvo (fw 1 tip 1) (answer 200 (body fix-spawn-replied)))
  ;<  cyz=(list card)  bind:m  (do-arvo (fw 1 root 1) (answer 200 (body fix-root)))
  ::  no verdict for ourselves
  ;<  ~                bind:m  (ex-tags cyz ~[%rest %tick])
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/api/state' & ~ '')
  =/  jon  (need (key-of (json-of caz) 'own'))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'state')) !>(`(unit json)`[~ %s 'verified']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'match')) !>(`(unit json)`[~ %b &]))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'x')) !>(`(unit json)`[~ %b &]))
  ::  everything the identity card shows.  our own tip has a reply under it:
  ::  that is shown, and it is no failure
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'why')) !>(nul))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'nym')) !>(`(unit json)`[~ %s nym]))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'handle')) !>(`(unit json)`[~ %s 'alice']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'name')) !>(`(unit json)`[~ %s 'Alice']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'author')) !>(`(unit json)`[~ %s '42']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'root')) !>(`(unit json)`[~ %s '2000000000000000000']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'tip')) !>(`(unit json)`[~ %s '2000000000000000111']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'events')) !>(`(unit json)`[~ %n '1']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'life')) !>(`(unit json)`[~ %n '1']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'rift')) !>(`(unit json)`[~ %n '0']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'jael_life')) !>(`(unit json)`[~ %n '1']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'jael_rift')) !>(`(unit json)`[~ %n '0']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'fief')) !>(nul))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'created')) !>(`(unit json)`[~ %s born]))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'replies')) !>(`(unit json)`[~ %n '1']))
  ;<  ~                bind:m  (ex-equal !>((is-num (key-of jon 'checked'))) !>(&))
  ;<  ~                bind:m  (ex-equal !>((key-of (json-of caz) 'ids')) !>(`(unit json)`[~ %a ~]))
  ::  a writ for ourselves is refused
  ;<  ~                bind:m  (set-sap /jael)
  ;<  caz=(list card)  bind:m  (do-watch /writs)
  ;<  caz=(list card)  bind:m  (do-poke %noun writ-raw)
  ;<  ~                bind:m  (ex-tags caz ~)
  ::  jael asks for our pass
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`*`[%jael-anew %x]))
  %+  ex-cards  caz
  ~[(ex-fact ~[/writs] %anew-response !>(`anew-response`[%x pas]))]
++  test-own-checked-is-the-last-success
  ::  "checked" of our own identity is the last time our thread VERIFIED.  a
  ::  later check that fails says why and leaves that time alone
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  (jab-bowl |=(b=bowl b(our who, src who)))
  ;<  ~                bind:m  (set-scry-gate (fake-jael `1 `0))
  ;<  caz=(list card)  bind:m  (do-init %x x-agent)
  ;<  cuz=(list card)  bind:m  (do-arvo (fw 1 tip 1) (answer 200 (body fix-spawn)))
  ;<  cyz=(list card)  bind:m  (do-arvo (fw 1 root 1) (answer 200 (body fix-root)))
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/api/state' & ~ '')
  =/  one  (need (key-of (json-of caz) 'own'))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'state')) !>(`(unit json)`[~ %s 'verified']))
  ;<  ~                bind:m  (ex-equal !>((is-num (key-of one 'checked'))) !>(&))
  ::  an hour later the tip does not load (the control post does)
  ;<  ~                bind:m  (wait ~h1)
  ;<  caz=(list card)  bind:m  (do-poke %noun !>([%recheck who]))
  ;<  ~                bind:m  (ex-tags caz ~[%fetch %wait])
  ;<  cuz=(list card)  bind:m  (do-arvo (fw 2 tip 1) (answer 404 ''))
  ;<  cyz=(list card)  bind:m  (do-arvo (fw 2 20 1) (answer 200 (body fix-canary)))
  ;<  sat=state-1      bind:m  get-state
  =/  i  (~(got by ids.sat) who)
  ;<  ~                bind:m  (ex-equal !>([mine.sat why.i (sub tried.i checked.i)]) !>([`(unit @tas)`[~ %gone] `(unit @tas)`[~ %gone] ~h1]))
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/api/state' & ~ '')
  =/  two  (need (key-of (json-of caz) 'own'))
  ;<  ~                bind:m  (ex-equal !>((key-of two 'state')) !>(`(unit json)`[~ %s 'failed']))
  ;<  ~                bind:m  (ex-equal !>((key-of two 'why')) !>(`(unit json)`[~ %s 'gone']))
  ;<  ~                bind:m  (ex-equal !>((key-of two 'checked')) !>((key-of one 'checked')))
  ::  what was learned at the last success is still shown
  ;<  ~                bind:m  (ex-equal !>((key-of two 'handle')) !>(`(unit json)`[~ %s 'alice']))
  ::  control: no verdict and no stale notice for ourselves, whatever happened
  (ex-equal !>((rv :(weld cuz cyz))) !>(`(list @tas)`~))
++  test-progress-is-not-an-answer
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  ~                bind:m  (set-sap /jael)
  ;<  caz=(list card)  bind:m  (do-poke %noun writ-raw)
  ;<  ~                bind:m  (set-sap /)
  ;<  pre=state-1      bind:m  get-state
  ;<  caz=(list card)  bind:m
    (do-arvo (fw 1 tip 1) `sign-arvo`[%iris %http-response %progress [200 ~] 0 ~ ~])
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  now=state-1      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(now) !>(pre))
  ::  malformed and foreign wires are ignored
  ;<  caz=(list card)  bind:m  (do-arvo /f/x/y/z (answer 200 (body fix-spawn)))
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  caz=(list card)  bind:m  (do-arvo /nope `sign-arvo`[%behn %wake ~])
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  caz=(list card)  bind:m  (do-arvo /tick/(scot %da ~2000.1.2) `sign-arvo`[%behn %wake ~])
  ;<  ~                bind:m  (ex-tags caz ~)
  ::  the later %finished is taken
  ;<  caz=(list card)  bind:m  (do-arvo (fw 1 tip 1) (answer 200 (body fix-spawn)))
  ;<  ~                bind:m  (ex-tags caz ~[%rest %fetch %wait])
  ::  our own deadline: cancel, then the next attempt
  ;<  caz=(list card)  bind:m  (do-arvo (wir:x-core %t 1 root 1) `sign-arvo`[%behn %wake ~])
  (ex-tags caz ~[%cancel %fetch %wait])
::
::  --- operator surface
::
++  test-config-by-post
  ::  the refresh interval is the only setting
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  sat=state-1      bind:m  get-state
  =/  tok  (scot %uv csrf.sat)
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/config' & (with-csrf tok) '{"refresh":7200}')
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(200))
  ;<  sat=state-1      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(refresh.sat) !>(~h2))
  ::  "strict" is gone: alone it is not a config body, and beside "refresh"
  ::  it is ignored
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/config' & (with-csrf tok) '{"strict":true}')
  ;<  ~                bind:m  (ex-http caz 400 'bad-json')
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/config' & (with-csrf tok) '{"strict":true,"refresh":10800}')
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(200))
  ;<  now=state-1      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(now) !>(sat(refresh ~h3)))
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/config' & (with-csrf tok) '{}')
  ;<  ~                bind:m  (ex-http caz 400 'bad-json')
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/config' & (with-csrf tok) '{"refresh":"7200"}')
  ;<  ~                bind:m  (ex-http caz 400 'bad-json')
  ::  the route of the operator accept is gone
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/accept' & (with-csrf tok) ship-body)
  ;<  ~                bind:m  (ex-http caz 404 'not-found')
  ;<  end=state-1      bind:m  get-state
  (ex-equal !>(end) !>(now))
++  test-replies-are-information
  ::  the tip has a reply under it.  it verifies like any other, and the
  ::  record and the json differ from a reply-free one by the count alone
  =/  bare
    %-  eval-mare
    =/  m  (mare ,~)
    ^-  form:m
    ;<  ~                bind:m  setup
    ;<  caz=(list card)  bind:m  (verify (body fix-spawn))
    ;<  cuz=(list card)  bind:m  (verify-twin (body fix-spawn-replied))
    ;<  ~                bind:m  (ex-equal !>((verdicts caz)) !>((verdicts cuz)))
    (ex-equal !>((tags caz)) !>((tags cuz)))
  %+  weld  bare
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  caz=(list card)  bind:m  (verify (body fix-spawn-replied))
  ;<  ~                bind:m
    %+  ex-equal  !>((verdicts caz))
    !>(`(list verdict)`~[[%x who `[0 1 (my ~[[1 [2 pas]]]) ~ ~]]])
  ;<  sat=state-1      bind:m  get-state
  =/  i  (~(got by ids.sat) who)
  ;<  ~                bind:m  (ex-equal !>([status source attested replies.proof]:i) !>([%verified %packet & 1]))
  ;<  ~                bind:m  (ex-equal !>(cold.sat) !>(*(map @p chill)))
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/api/state' & ~ '')
  =/  jon  (json-of caz)
  =/  ids  (need (key-of jon 'ids'))
  ?>  ?=([%a ^] ids)
  =/  one  i.p.ids
  ;<  ~                bind:m  (ex-equal !>((key-of one 'ship')) !>(`(unit json)`[~ %s (scot %p who)]))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'nym')) !>(`(unit json)`[~ %s nym]))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'handle')) !>(`(unit json)`[~ %s 'alice']))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'name')) !>(`(unit json)`[~ %s 'Alice']))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'author')) !>(`(unit json)`[~ %s '42']))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'root')) !>(`(unit json)`[~ %s '2000000000000000000']))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'tip')) !>(`(unit json)`[~ %s '2000000000000000111']))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'life')) !>(`(unit json)`[~ %n '1']))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'rift')) !>(`(unit json)`[~ %n '0']))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'fief')) !>(`(unit json)`[~ ~]))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'created')) !>(`(unit json)`[~ %s born]))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'replies')) !>(`(unit json)`[~ %n '1']))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'status')) !>(`(unit json)`[~ %s 'verified']))
  ;<  ~                bind:m  (ex-equal !>((is-num (key-of one 'checked'))) !>(&))
  ::  the keys of the settled-tip rule are gone, in both forms of the state
  ;<  ~                bind:m  (ex-equal !>((key-of one 'loose')) !>(`(unit json)`~))
  ;<  ~                bind:m  (ex-equal !>((key-of one 'accepted')) !>(`(unit json)`~))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'strict')) !>(`(unit json)`~))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'csrf')) !>(`(unit json)`[~ %s (scot %uv csrf.sat)]))
  ;<  pek=(unit (unit cage))  bind:m  (get-peek /x/state)
  =/  pej  !<(json q:(need (need pek)))
  ;<  ~                bind:m  (ex-equal !>((key-of pej 'csrf')) !>(`(unit json)`~))
  ;<  ~                bind:m  (ex-equal !>((key-of pej 'strict')) !>(`(unit json)`~))
  (ex-equal !>((key-of pej 'ids')) !>(`(unit json)`[~ ids]))
::
::  --- the fork rule through the agent (SPEC 7.1, 10.5)
::
++  test-fork-switch-gives-ruin-then-verdict
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ::  the LATER %spawn reply is seen first and installed
  ;<  caz=(list card)  bind:m  (verify (body fix-spawn))
  ;<  ~                bind:m  (ex-equal !>((rv caz)) !>(`(list @tas)`~[%verdict]))
  ;<  one=state-1      bind:m  get-state
  ::  then jael forwards the attestation of the EARLIER reply: same comet,
  ::  same life, another key.  the pin is replaced: %ruin, then the verdict
  ;<  caz=(list card)  bind:m
    (walk-as 2 writ-early tip-early (body fix-spawn-early))
  ;<  ~                bind:m  (ex-equal !>((rv caz)) !>(`(list @tas)`~[%ruin %verdict]))
  ;<  ~                bind:m
    (ex-equal !>((skim caz |=(c=card =(%ruin (tag-of c))))) !>(~[(ruin-card:x-core who)]))
  ;<  ~                bind:m
    %+  ex-equal  !>((verdicts caz))
    !>(`(list verdict)`~[[%x who `[0 1 (my ~[[1 [2 pas-early]]]) ~ ~]]])
  ;<  sat=state-1      bind:m  get-state
  =/  i  (~(got by ids.sat) who)
  ;<  ~                bind:m
    %+  ex-equal  !>([pas tip chain]:proof.i)
    !>([pas-early tip-early `(list @ud)`~[tip-early]])
  ;<  ~                bind:m
    %+  ex-equal  !>([status source attested rival first]:i)
    !>([%verified %packet & `(unit @ud)`[~ tip] first:(~(got by ids.one) who)])
  ::  the later branch again: ignored, cached, and jael hears nothing
  ;<  caz=(list card)  bind:m  (walk-as 3 writ-raw tip (body fix-spawn))
  ;<  ~                bind:m  (ex-equal !>((rv caz)) !>(`(list @tas)`~))
  ;<  end=state-1      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>((~(got by ids.end) who)) !>(i))
  ;<  ~                bind:m
    %+  ex-equal  !>((bind (~(get by cold.end) who) |=(c=chill [why tip]:c)))
    !>(`(unit [@tas @ud])`[~ %conflict tip])
  ::  the same by URL
  ;<  caz=(list card)  bind:m  (do-poke %noun !>([%add tip]))
  ;<  cuz=(list card)  bind:m  (do-arvo (fw 4 tip 1) (answer 200 (body fix-spawn)))
  ;<  cyz=(list card)  bind:m  (do-arvo (fw 4 root 1) (answer 200 (body fix-root)))
  ;<  ~                bind:m  (ex-equal !>((rv cyz)) !>(`(list @tas)`~))
  ;<  r=(unit (unit cage))  bind:m  (get-peek /x/add/(scot %ud tip))
  =/  jof  |=(r=(unit (unit cage)) !<(json q:(need (need r))))
  ;<  ~                bind:m  (ex-equal !>((key-of (jof r) 'why')) !>(`(unit json)`[~ %s 'conflict']))
  ::  what the UI reads: the pinned tip, and the losing branch as "rival"
  ;<  r=(unit (unit cage))  bind:m  (get-peek /x/peer/(scot %p who))
  ;<  ~                bind:m  (ex-equal !>((key-of (jof r) 'tip')) !>(`(unit json)`[~ %s '2000000000000000055']))
  ;<  ~                bind:m  (ex-equal !>((key-of (jof r) 'rival')) !>(`(unit json)`[~ %s '2000000000000000111']))
  (ex-equal !>((key-of (jof r) 'chain')) !>(`(unit json)`[~ %a ~[[%s '2000000000000000055']]]))
++  test-fork-switch-keeps-a-fief-jael-holds
  ::  SPEC 6.4: jael holds a fief for the ship (read from its /fief scry) and
  ::  the winning branch states none: the verdict carries the held fief,
  ::  never a withdrawal; the record says what the thread says
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  caz=(list card)  bind:m  (verify (body fix-spawn))
  ;<  ~                bind:m  (set-scry-gate (fake-jael-held `1 `0))
  ;<  caz=(list card)  bind:m
    (walk-as 2 writ-early tip-early (body fix-spawn-early))
  ;<  ~                bind:m  (ex-equal !>((rv caz)) !>(`(list @tas)`~[%ruin %verdict]))
  ;<  ~                bind:m
    %+  ex-equal  !>((verdicts caz))
    !>(`(list verdict)`~[[%x who `[0 1 (my ~[[1 [2 pas-early]]]) `who `held]]])
  ;<  sat=state-1      bind:m  get-state
  =/  i  (~(got by ids.sat) who)
  %+  ex-equal  !>([pas.proof fief.point.proof sponsor.point.proof]:i)
  !>([pas-early `(unit fief)`~ `(unit @p)`~])
++  test-fork-winner-first-then-loser
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  caz=(list card)  bind:m
    (walk-as 1 writ-early tip-early (body fix-spawn-early))
  ;<  ~                bind:m  (ex-equal !>((rv caz)) !>(`(list @tas)`~[%verdict]))
  ;<  one=state-1      bind:m  get-state
  ;<  caz=(list card)  bind:m  (walk-as 2 writ-raw tip (body fix-spawn))
  ;<  ~                bind:m  (ex-equal !>((rv caz)) !>(`(list @tas)`~))
  ;<  two=state-1      bind:m  get-state
  =/  i  (~(got by ids.two) who)
  ;<  ~                bind:m  (ex-equal !>(i) !>(=+((~(got by ids.one) who) -(rival `tip))))
  (ex-equal !>(pas.proof.i) !>(pas-early))
++  test-http-matrix
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  sat=state-1      bind:m  get-state
  =/  tok  (scot %uv csrf.sat)
  =/  good  '{"tip":"2000000000000000111"}'
  ::  the page
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x' | ~ '')
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(307))
  ;<  ~                bind:m
    (ex-equal !>((head-of caz 'location')) !>(`(unit @t)`[~ '/~/login?redirect=/apps/x']))
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x' & ~ '')
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(200))
  ;<  ~                bind:m  (ex-equal !>((head-of caz 'content-type')) !>(`(unit @t)`[~ 'text/html']))
  ;<  ~                bind:m  (ex-equal !>((head-of caz 'cache-control')) !>(`(unit @t)`[~ 'no-store']))
  ;<  ~                bind:m  (ex-equal !>((head-of caz 'x-content-type-options')) !>(`(unit @t)`[~ 'nosniff']))
  ;<  ~                bind:m  (ex-equal !>((head-of caz 'referrer-policy')) !>(`(unit @t)`[~ 'no-referrer']))
  ;<  ~                bind:m  (ex-equal !>(?=(^ (head-of caz 'content-security-policy'))) !>(&))
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/' & ~ '')
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(200))
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/' | ~ '')
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(307))
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x' & ~ '')
  ;<  ~                bind:m  (ex-http caz 405 'method')
  ::  static files need no session
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/app.js' | ~ '')
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(200))
  ;<  ~                bind:m  (ex-equal !>((head-of caz 'content-type')) !>(`(unit @t)`[~ 'text/javascript']))
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/style.css' | ~ '')
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(200))
  ::  the state
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/api/state' | ~ '')
  ;<  ~                bind:m  (ex-http caz 401 'auth')
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/api/state' & ~ '')
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(200))
  ;<  ~                bind:m  (ex-equal !>((key-of (json-of caz) 'csrf')) !>(`(unit json)`[~ %s tok]))
  ;<  ~                bind:m  (ex-equal !>((key-of (json-of caz) 'registered')) !>(`(unit json)`[~ %b &]))
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/state' & (with-csrf tok) '{}')
  ;<  ~                bind:m  (ex-http caz 405 'method')
  ::  a change: session, token, content type, size, body - in that order
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/add' | (with-csrf tok) good)
  ;<  ~                bind:m  (ex-http caz 401 'auth')
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/add' & json-hed good)
  ;<  ~                bind:m  (ex-http caz 403 'csrf')
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/add' & ~[['content-type' 'application/json'] ['x-csrf-token' '0v1']] good)
  ;<  ~                bind:m  (ex-http caz 403 'csrf')
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/add' & ~[['content-type' 'text/plain'] ['x-csrf-token' tok]] good)
  ;<  ~                bind:m  (ex-http caz 415 'content-type')
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/add' & ~[['x-csrf-token' tok]] good)
  ;<  ~                bind:m  (ex-http caz 415 'content-type')
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/add' & (with-csrf tok) (crip (weld "\{\"tip\":\"1\",\"x\":\"" (weld (reap 4.096 'a') "\"}"))))
  ;<  ~                bind:m  (ex-http caz 413 'too-large')
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/add' & (with-csrf tok) '')
  ;<  ~                bind:m  (ex-http caz 400 'bad-json')
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/add' & (with-csrf tok) '{"tip":')
  ;<  ~                bind:m  (ex-http caz 400 'bad-json')
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/add' & (with-csrf tok) '[1]')
  ;<  ~                bind:m  (ex-http caz 400 'bad-json')
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/add' & (with-csrf tok) '{"tip":"007"}')
  ;<  ~                bind:m  (ex-http caz 400 'bad-id')
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/add' & (with-csrf tok) '{"tip":2000000000000000111}')
  ;<  ~                bind:m  (ex-http caz 400 'bad-id')
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/forget' & (with-csrf tok) '{"ship":"zod"}')
  ;<  ~                bind:m  (ex-http caz 400 'bad-ship')
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/api/add' & ~ '')
  ;<  ~                bind:m  (ex-http caz 405 'method')
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/api/nope' & ~ '')
  ;<  ~                bind:m  (ex-http caz 404 'not-found')
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/api-base' & (with-csrf tok) '{"url":"http://127.0.0.1:1"}')
  ;<  ~                bind:m  (ex-http caz 404 'not-found')
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/y' & ~ '')
  ;<  ~                bind:m  (ex-http caz 404 'not-found')
  ::  nothing above started a job
  ;<  sat=state-1      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>([jobs adds]:sat) !>([*(map @ud job) *(list added)]))
  ::  control: the good request is accepted and starts one
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/add' & (with-csrf tok) good)
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(202))
  ;<  ~                bind:m  (ex-equal !>((key-of (json-of caz) 'ok')) !>(`(unit json)`[~ %b &]))
  ;<  ~                bind:m  (ex-tags caz ~[%head %data %kick %fetch %wait])
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/block' & (with-csrf tok) ship-body)
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(200))
  ;<  sat=state-1      bind:m  get-state
  (ex-equal !>((~(has in block.sat) who)) !>(&))
++  test-http-with-a-guest-src
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  ~                bind:m  (set-src guest)
  ;<  caz=(list card)  bind:m  (do-watch /http-response/e1)
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x' | ~ '')
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(307))
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/style.css' | ~ '')
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(200))
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/api/state' | ~ '')
  ;<  ~                bind:m  (ex-http caz 401 'auth')
  ::  ... while a %noun poke from that src is a nack
  (ex-fail (do-poke %noun !>([%refresh 7.200])))
++  test-peeks-answer
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  caz=(list card)  bind:m  (do-poke %noun !>([%add tip]))
  ;<  ~                bind:m  (ex-tags caz ~[%fetch %wait])
  ;<  cuz=(list card)  bind:m  (do-arvo (fw 1 tip 1) (answer 200 (body fix-spawn)))
  ;<  cyz=(list card)  bind:m  (do-arvo (fw 1 root 1) (answer 200 (body fix-root)))
  ;<  ~                bind:m  (ex-equal !>((lent (verdicts cyz))) !>(1))
  =/  nul  `json`~
  =/  jof  |=(r=(unit (unit cage)) !<(json q:(need (need r))))
  ;<  r=(unit (unit cage))  bind:m  (get-peek /x/registered)
  ;<  ~                bind:m  (ex-equal !>(q.q:(need (need r))) !>(&))
  ;<  r=(unit (unit cage))  bind:m  (get-peek /x/state)
  ;<  ~                bind:m  (ex-equal !>((key-of (jof r) 'our')) !>(`(unit json)`[~ %s '~zod']))
  ;<  r=(unit (unit cage))  bind:m  (get-peek /x/own)
  ;<  ~                bind:m  (ex-equal !>((key-of (jof r) 'state')) !>(`(unit json)`[~ %s 'none']))
  ;<  r=(unit (unit cage))  bind:m  (get-peek /x/peer/(scot %p who))
  ;<  ~                bind:m  (ex-equal !>((key-of (jof r) 'source')) !>(`(unit json)`[~ %s 'manual']))
  ;<  ~                bind:m  (ex-equal !>((key-of (jof r) 'attested')) !>(`(unit json)`[~ %b |]))
  ;<  ~                bind:m  (ex-equal !>((key-of (jof r) 'author')) !>(`(unit json)`[~ %s '42']))
  ;<  ~                bind:m  (ex-equal !>((key-of (jof r) 'handle')) !>(`(unit json)`[~ %s 'alice']))
  ;<  ~                bind:m  (ex-equal !>((key-of (jof r) 'created')) !>(`(unit json)`[~ %s born]))
  ;<  ~                bind:m  (ex-equal !>((key-of (jof r) 'x')) !>(`(unit json)`~))
  ;<  r=(unit (unit cage))  bind:m  (get-peek /x/peer/(scot %p ~nec))
  ;<  ~                bind:m  (ex-equal !>((jof r)) !>(nul))
  ;<  r=(unit (unit cage))  bind:m  (get-peek /x/peer/nonsense)
  ;<  ~                bind:m  (ex-equal !>((jof r)) !>(nul))
  ;<  r=(unit (unit cage))  bind:m  (get-peek /x/add/(scot %ud tip))
  ;<  ~                bind:m  (ex-equal !>((key-of (jof r) 'state')) !>(`(unit json)`[~ %s 'verified']))
  ;<  ~                bind:m  (ex-equal !>((key-of (jof r) 'ship')) !>(`(unit json)`[~ %s (scot %p who)]))
  ;<  r=(unit (unit cage))  bind:m  (get-peek /x/add/(scot %ud 5))
  ;<  ~                bind:m  (ex-equal !>((jof r)) !>(nul))
  ;<  r=(unit (unit cage))  bind:m  (get-peek /x/add/'2000000000000000111')
  ;<  ~                bind:m  (ex-equal !>((jof r)) !>(nul))
  ;<  r=(unit (unit cage))  bind:m  (get-peek /x/add/(scot %ud 0))
  (ex-equal !>((jof r)) !>(nul))
++  test-api-base-rechecks-our-own-chain
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  (jab-bowl |=(b=bowl b(our who, src who)))
  ;<  ~                bind:m  (set-scry-gate (fake-jael `1 `0))
  ;<  caz=(list card)  bind:m  (do-init %x x-agent)
  ::  the real endpoint does not know a mock identity
  ;<  caz=(list card)  bind:m  (do-arvo (fw 1 tip 1) (answer 404 ''))
  ;<  sat=state-1      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(mine.sat) !>(`(unit @tas)`[~ %gone]))
  ;<  caz=(list card)  bind:m  (do-poke %noun !>([%api-base 'http://127.0.0.1:8787']))
  ;<  ~                bind:m  (ex-tags caz ~[%fetch %wait])
  ;<  sat=state-1      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>([mine base]:sat) !>([`(unit @tas)`~ 'http://127.0.0.1:8787']))
  ::  and there is no way to it over http
  (ex-equal !>(~(wyt by jobs.sat)) !>(1))
--
