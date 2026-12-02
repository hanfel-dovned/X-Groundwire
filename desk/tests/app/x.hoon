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
  ==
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
  =/  m  (mare ,state-0)
  ^-  form:m
  ;<  sav=vase  bind:m  get-save
  (pure:m !<(state-0 sav))
::  pokes and signs
::
++  writ-typed  !>(`jael-poke`[%jael-writ %x who pas])
++  writ-raw    !>(`*`[%jael-writ %x who pas])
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
++  test-init-cards-and-strict-off
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  (set-scry-gate (fake-jael `1 `0))
  ;<  caz=(list card)  bind:m  (do-init %x x-agent)
  ;<  ~                bind:m
    (ex-cards caz ~[(ex-card anex-card:x-core) (ex-card connect)])
  ;<  sat=state-0      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(strict.sat) !>(|))
  ::  which is why +on-init pins it: the mold's default is strict
  ;<  ~                bind:m  (ex-equal !>(strict:*state-0) !>(&))
  ;<  ~                bind:m  (ex-equal !>([next bucket base refresh]:sat) !>([1 [60 *@da] '' ~d1]))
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
  ;<  caz=(list card)  bind:m  (do-poke %noun !>([%strict &]))
  ;<  ~                bind:m  (ex-fail (do-load x-agent `!>(%garbage)))
  ;<  ~                bind:m  (ex-fail (do-load x-agent `!>([%1 ~])))
  ;<  ~                bind:m  (ex-fail (do-load x-agent `!>(~)))
  ::  the running agent keeps its state; it is not the +on-init state
  ;<  sat=state-0      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(strict.sat) !>(&))
  ::  control: its own state loads
  ;<  cuz=(list card)  bind:m  (do-load x-agent ~)
  ;<  sat=state-0      bind:m  get-state
  (ex-equal !>(strict.sat) !>(&))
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
  ;<  sat=state-0      bind:m  get-state
  =/  i  (~(got by ids.sat) who)
  (ex-equal !>([status source attested loose]:i) !>([%verified %packet & |]))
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
  ;<  pre=state-0      bind:m  get-state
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
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`*`[%add 5]))
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  now=state-0      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(now) !>(pre))
  ::  a remote poke is a nack
  ;<  ~                bind:m  (set-src ~nec)
  ;<  ~                bind:m  (ex-fail (do-poke %noun writ-raw))
  ;<  ~                bind:m  (ex-fail (do-poke %noun !>([%strict &])))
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
  ;<  sat=state-0      bind:m  get-state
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
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'state')) !>(`(unit json)`[~ %s 'pending']))
  ;<  cuz=(list card)  bind:m  (do-arvo (fw 1 tip 1) (answer 200 (body fix-spawn)))
  ;<  cyz=(list card)  bind:m  (do-arvo (fw 1 root 1) (answer 200 (body fix-root)))
  ::  no verdict for ourselves
  ;<  ~                bind:m  (ex-tags cyz ~[%rest %tick])
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/api/state' & ~ '')
  =/  jon  (need (key-of (json-of caz) 'own'))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'state')) !>(`(unit json)`[~ %s 'verified']))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'match')) !>(`(unit json)`[~ %b &]))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'x')) !>(`(unit json)`[~ %b &]))
  ::  a writ for ourselves is refused
  ;<  ~                bind:m  (set-sap /jael)
  ;<  caz=(list card)  bind:m  (do-watch /writs)
  ;<  caz=(list card)  bind:m  (do-poke %noun writ-raw)
  ;<  ~                bind:m  (ex-tags caz ~)
  ::  jael asks for our pass
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`*`[%jael-anew %x]))
  %+  ex-cards  caz
  ~[(ex-fact ~[/writs] %anew-response !>(`anew-response`[%x pas]))]
++  test-progress-is-not-an-answer
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  ~                bind:m  (set-sap /jael)
  ;<  caz=(list card)  bind:m  (do-poke %noun writ-raw)
  ;<  ~                bind:m  (set-sap /)
  ;<  pre=state-0      bind:m  get-state
  ;<  caz=(list card)  bind:m
    (do-arvo (fw 1 tip 1) `sign-arvo`[%iris %http-response %progress [200 ~] 0 ~ ~])
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  now=state-0      bind:m  get-state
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
++  test-strict-by-poke-and-by-post
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  caz=(list card)  bind:m  (do-poke %noun !>([%strict &]))
  ;<  ~                bind:m  (ex-tags caz ~)
  ;<  sat=state-0      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(strict.sat) !>(&))
  ;<  caz=(list card)  bind:m  (do-poke %noun !>(`*`[%strict |]))
  ;<  sat=state-0      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(strict.sat) !>(|))
  =/  tok  (scot %uv csrf.sat)
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/config' & (with-csrf tok) '{"strict":true}')
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(200))
  ;<  sat=state-0      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(strict.sat) !>(&))
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/config' & (with-csrf tok) '{"strict":false,"refresh":7200}')
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(200))
  ;<  sat=state-0      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>([strict refresh]:sat) !>([| ~h2]))
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/config' & (with-csrf tok) '{}')
  ;<  ~                bind:m  (ex-http caz 400 'bad-json')
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/config' & (with-csrf tok) '{"strict":"yes"}')
  (ex-http caz 400 'bad-json')
++  test-loose-and-accept
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ::  strict is off: a tip with replies verifies and is flagged
  ;<  caz=(list card)  bind:m  (verify (body fix-spawn-replied))
  ;<  ~                bind:m  (ex-equal !>((lent (verdicts caz))) !>(1))
  ;<  sat=state-0      bind:m  get-state
  ;<  ~                bind:m
    (ex-equal !>([loose accepted]:(~(got by ids.sat) who)) !>([& |]))
  ::  the state json carries both settings
  ;<  caz=(list card)  bind:m  (req %'GET' '/apps/x/api/state' & ~ '')
  =/  jon  (json-of caz)
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'strict')) !>(`(unit json)`[~ %b |]))
  =/  ids  (need (key-of jon 'ids'))
  ?>  ?=([%a ^] ids)
  ;<  ~                bind:m  (ex-equal !>((key-of i.p.ids 'loose')) !>(`(unit json)`[~ %b &]))
  ;<  ~                bind:m  (ex-equal !>((key-of i.p.ids 'ship')) !>(`(unit json)`[~ %s (scot %p who)]))
  ;<  ~                bind:m  (ex-equal !>((key-of jon 'csrf')) !>(`(unit json)`[~ %s (scot %uv csrf.sat)]))
  ::  the scry has the same object without the token
  ;<  pek=(unit (unit cage))  bind:m  (get-peek /x/state)
  =/  pej  !<(json q:(need (need pek)))
  ;<  ~                bind:m  (ex-equal !>((key-of pej 'csrf')) !>(`(unit json)`~))
  ;<  ~                bind:m  (ex-equal !>((key-of pej 'strict')) !>(`(unit json)`[~ %b |]))
  ::  POST /accept
  ;<  caz=(list card)  bind:m
    (req %'POST' '/apps/x/api/accept' & (with-csrf (scot %uv csrf.sat)) ship-body)
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(200))
  ;<  ~                bind:m  (ex-tags caz ~[%head %data %kick])
  ;<  sat=state-0      bind:m  get-state
  (ex-equal !>([loose accepted]:(~(got by ids.sat) who)) !>([| &]))
++  test-http-matrix
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  sat=state-0      bind:m  get-state
  =/  tok  (scot %uv csrf.sat)
  =/  good  '{"tip":"2000000000000000111","accept":false}'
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
  ;<  sat=state-0      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>([jobs adds]:sat) !>([*(map @ud job) *(list added)]))
  ::  control: the good request is accepted and starts one
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/add' & (with-csrf tok) good)
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(202))
  ;<  ~                bind:m  (ex-equal !>((key-of (json-of caz) 'ok')) !>(`(unit json)`[~ %b &]))
  ;<  ~                bind:m  (ex-tags caz ~[%head %data %kick %fetch %wait])
  ;<  caz=(list card)  bind:m  (req %'POST' '/apps/x/api/block' & (with-csrf tok) ship-body)
  ;<  ~                bind:m  (ex-equal !>((sas-of caz)) !>(200))
  ;<  sat=state-0      bind:m  get-state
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
  (ex-fail (do-poke %noun !>([%strict &])))
++  test-peeks-answer
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  ~                bind:m  setup
  ;<  caz=(list card)  bind:m  (do-poke %noun !>([%add tip |]))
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
  ;<  sat=state-0      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>(mine.sat) !>(`(unit @tas)`[~ %gone]))
  ;<  caz=(list card)  bind:m  (do-poke %noun !>([%api-base 'http://127.0.0.1:8787']))
  ;<  ~                bind:m  (ex-tags caz ~[%fetch %wait])
  ;<  sat=state-0      bind:m  get-state
  ;<  ~                bind:m  (ex-equal !>([mine base]:sat) !>([`(unit @tas)`~ 'http://127.0.0.1:8787']))
  ::  and there is no way to it over http
  (ex-equal !>(~(wyt by jobs.sat)) !>(1))
--
