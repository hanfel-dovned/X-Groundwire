::  app/x.hoon: %x, the Jael domain verifier for comets backed by a thread on X.
::
::    this file is plumbing: state versioning, Jael registration, the poke
::    gate, Iris and Behn signs, Eyre.  every decision is made in lib/x-core
::    (jobs, policy, refresh) and lib/x-verify (the chain walk).
::
::    Jael contract (SPEC 10): we register /writs with %anex, Jael watches it
::    and pokes us [%jael-writ %x who pass] and [%jael-anew %x] as %noun.  on
::    /writs we give %verdict (always positive), %stale-notice and
::    %anew-response, and never any other mark.
::
/-  *x
/+  default-agent, dbug, schooner, server, mnemonyms
/+  *x-codec, *x-post, *x-verify, x-core, x-json
/*  index  %html  /app/x/index/html
/*  appjs  %js  /app/x/app/js
/*  style  %css  /app/x/style/css
/*  words  %txt  /fil/wordlists/english/txt
|%
+$  card  card:agent:gall
--
%-  agent:dbug
=|  state-1
=*  state  -
^-  agent:gall
=<
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
    hc    ~(. +> bowl)
::
++  on-init
  ^-  (quip card _this)
  ::  every field is written out: nothing is left to a mold's default
  ::
  =.  state
    ^-  state-1
    :*  %1
        1                                       ::  next
        ~                                       ::  jobs
        ~                                       ::  queue
        ~                                       ::  ids
        ~                                       ::  cold
        ~                                       ::  adds
        ~                                       ::  block
        [bucket-cap:x-core now.bowl]            ::  bucket
        0                                       ::  bad
        ~                                       ::  halt
        ~                                       ::  tick
        ~                                       ::  mine
        `@uv`(end [3 16] eny.bowl)              ::  csrf
        refresh-default:x-core                  ::  refresh
        ''                                      ::  base: the real endpoint
    ==
  =^  own  state  own-check:hc
  :_  this
  :*  anex-card:x-core
      connect-card:hc
      own
  ==
::
++  on-save
  ^-  vase
  !>(state)
::
++  on-load
  |=  =vase
  ^-  (quip card _this)
  ::  no +mole and no fallback: a state we cannot read crashes the load, and
  ::  gall keeps the running agent and its state (SPEC 7).  falling back to
  ::  the +on-init state would drop every pin, the blocklist and the floor
  ::
  =/  old  !<(versioned-state vase)
  =/  was=?(%0 %1)  -.old
  =.  state
    ?-  -.old
      %1  old
      %0  (from-0:hc old)
    ==
  =/  heal=(list card)  ?:(reg:hc ~ ~[anex-card:x-core])
  =^  tic  state  retick:xc:hc
  ::  our own chain is walked when we hold no record of it, and once after
  ::  the migration from state 0 (the record gains the root's date)
  ::
  =^  own  state
    ?:  &(?=(%1 was) (~(has by ids.state) our.bowl))  `state
    own-check:hc
  :_  this
  :(weld ~[connect-card:hc] heal tic own)
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ?+    mark  (on-poke:def mark vase)
      %noun
    ?>  =(our src):bowl
    =^  caz  state  (poke-noun:hc q.vase)
    [caz this]
  ::
      %handle-http-request
    ::  no assertion on src: eyre passes the request's own identity, a guest
    ::  @p for a browser that is not logged in
    ::
    =^  caz  state
      (http:hc !<([eyre-id=@ta =inbound-request:eyre] vase))
    [caz this]
  ==
::
++  on-watch
  |=  =path
  ^-  (quip card _this)
  ?+    path  (on-watch:def path)
      [%writs ~]
    ::  only jael may subscribe, so that "a [our /writs] subscriber exists"
    ::  means "jael is listening".  no cards, no scry (SPEC 10.2)
    ::
    ?>  &(=(our.bowl src.bowl) =(/jael sap.bowl))
    `this
  ::
      [%http-response *]
    `this
  ==
::
++  on-arvo
  |=  [=wire sign=sign-arvo]
  ^-  (quip card _this)
  =^  caz  state  (arvo:hc wire sign)
  [caz this]
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?+    path  (on-peek:def path)
      [%x %registered ~]  ``noun+!>(reg:hc)
      [%x %state ~]
    ``json+!>((state-json:x-json env:hc state own-json:hc ~))
  ::
      [%x %own ~]  ``json+!>(own-json:hc)
      [%x %peer @ ~]
    =/  who  (slaw %p i.t.t.path)
    ``json+!>(`json`?~(who ~ (peer-json:hc u.who)))
  ::
      [%x %add @ ~]
    =/  tip  (slaw %ud i.t.t.path)
    ``json+!>(`json`?~(tip ~ (add-json:hc u.tip)))
  ==
::
++  on-agent  on-agent:def
++  on-leave  on-leave:def
++  on-fail   on-fail:def
--
::  helper core
::
|_  =bowl:gall
::
::  --- state migration (SPEC 7): state 0 had the .strict setting, the operator
::      accept on jobs and queue entries, and .accepted / .loose on a record.
::      those are dropped, with the negative-cache entries that rule made;
::      everything else is kept, the pins above all.  every field is written
::      out: nothing comes from a mold's default
::
++  from-0
  |=  old=state-0
  ^-  state-1
  :*  %1
      next.old
      (~(run by jobs.old) job-from-0)
      (turn queue.old |=([sub=subject src=source accept=?] [sub src]))
      (~(run by ids.old) ident-from-0)
      ::  a negative-cache entry made by the removed rule would keep a claim
      ::  out that is good now
      ::
      %-  ~(gas by *(map @p chill))
      (skip ~(tap by cold.old) |=([* c=chill] =(%unsettled why.c)))
      adds.old
      block.old
      bucket.old
      bad.old
      halt.old
      tick.old
      mine.old
      csrf.old
      refresh.old
      base.old
  ==
++  job-from-0
  |=  j=job-0
  ^-  job
  [subject.j source.j got.j out.j canary.j born.j]
::  +ident-from-0: .checked used to be the last attempt.  with no failure on
::  the record that attempt verified; else the last time we know it did is
::  .first.  the root's date was not kept: '' until the next check
::
++  ident-from-0
  |=  i=ident-0
  ^-  ident
  =/  p  proof.i
  :*  ^-  proof
      :*  who.p  pas.p  nym.p  point.p
          author.p  handle.p  name.p
          root.p  tip.p  chain.p  replies.p  until.p
          ''
      ==
      status.i
      source.i
      attested.i
      first.i
      ?~(why.i checked.i first.i)
      checked.i
      due.i
      strikes.i
      sick.i
      rival.i
      why.i
  ==
::
::  --- the env of lib/x-core (CONTRACT 4.1)
::
::  +reg: jael is watching /writs.  only jael can be this subscriber (+on-watch)
::
++  reg
  ^-  ?
  %+  lien  ~(val by sup.bowl)
  |=([who=ship pax=path] &(=(who our.bowl) =(pax /writs)))
++  nym-of
  |=  w=@p
  ^-  (unit @t)
  (mole |.(`@t`(de:ship:~(. me:mnemonyms [.y 128 words]) w)))
::  +lyfe, +ryft: unit scries that always answer.  never /pynt, /pont, or
::  /deed of another ship: they block, and a block is not caught by +mole
::
++  lyfe
  |=  w=@p
  ^-  (unit @ud)
  .^((unit @ud) %j /(scot %p our.bowl)/lyfe/(scot %da now.bowl)/(scot %p w))
++  ryft
  |=  w=@p
  ^-  (unit @ud)
  .^((unit @ud) %j /(scot %p our.bowl)/ryft/(scot %da now.bowl)/(scot %p w))
::  +fyef: the fief jael holds for a ship, from jael's whole route table (a
::  scry that always answers).  read when a verdict is built: SPEC 6.4
::
++  fyef
  |=  w=@p
  ^-  (unit fief)
  %-  ~(get by .^((map @p fief) %j /(scot %p our.bowl)/fief/(scot %da now.bowl)))
  w
++  env
  ^-  env:x-core
  [now.bowl our.bowl eny.bowl reg nym-of lyfe ryft fyef]
++  xc  ~(. xc:x-core [env state])
::  +own-pass: our own pass as jael holds it; ~ unless we are a comet
::
++  own-pass
  ^-  (unit @)
  ?.  ?=(%pawn (clan:title our.bowl))  ~
  =/  lyf
    .^(@ud %j /(scot %p our.bowl)/life/(scot %da now.bowl)/(scot %p our.bowl))
  ?:  =(1 lyf)
    =/  ded
      .^  [life=@ud pass=@ (unit @ux)]
        %j
        /(scot %p our.bowl)/deed/(scot %da now.bowl)/(scot %p our.bowl)/(scot %ud 1)
      ==
    `pass.ded
  =/  rin
    .^(@ %j /(scot %p our.bowl)/vein/(scot %da now.bowl)/(scot %ud lyf))
  (mole |.(`@`pub:ex:(nol:nu:cric:crypto rin)))
::  +own-x: our own pass and what it fixes, if it is an %x pass
::
++  own-x
  ^-  (unit [pas=@ kno=known])
  =/  op  own-pass
  ?~  op  ~
  =/  kno  (check-claim [our.bowl u.op] nym-of)
  ?.  ?=(%& -.kno)  ~
  `[u.op p.kno]
::  +own-check: walk our own chain (never gives a verdict: V1)
::
++  own-check
  ^-  (quip card _state)
  =/  ox  own-x
  ?~  ox  `state
  (enqueue:xc [%ship our.bowl pas.u.ox] %own)
++  connect-card
  ^-  card
  [%pass /eyre/connect %arvo %e %connect [~ /apps/x] %x]
::
::  --- pokes
::
++  poke-noun
  |=  non=*
  ^-  (quip card _state)
  =/  nope
    |=  why=tape
    ^-  (quip card _state)
    %-  (slog leaf+"x: ignored a %noun poke: {why}" ~)
    `state
  ?.  ?=(^ non)  (nope "not a cell")
  ::  the head tag first, then the mold-cast: jael's vase is typed *, and
  ::  ;; bails on a tag outside the union
  ::
  ?+    -.non  (nope "unknown tag")
      ?(%jael-writ %jael-anew)
    =/  pok  (mole |.(;;(jael-poke non)))
    ?~  pok  (nope "malformed jael poke")
    ::  unknown provenance fails closed: only jael's own pokes count
    ::
    ?.  =(/jael sap.bowl)  (nope "jael poke that is not from jael")
    ?-    -.u.pok
        %jael-writ
      ?.  =(%x dom.u.pok)  (nope "jael poke for another domain")
      (writ:xc who.u.pok pass.u.pok)
    ::
        %jael-anew
      ?.  =(%x dom.u.pok)  (nope "jael poke for another domain")
      anew
    ==
  ::
      ?(%add %recheck %forget %block %unblock %refresh %api-base)
    =/  a  (mole |.(;;(action non)))
    ?~  a  (nope "malformed action")
    (do-act u.a)
  ==
::  +anew: jael asks for our own pass
::
++  anew
  ^-  (quip card _state)
  =/  ox  own-x
  ?~  ox  `state
  ?.  reg  [~[anex-card:x-core] state]
  [~[(anew-card:x-core pas.u.ox)] state]
::  +do-act: one operator action, from a poke or from the UI
::
++  do-act
  |=  a=action
  ^-  (quip card _state)
  =^  caz  state  (act:xc a)
  ::  our own chain is walked again when test mode is entered (everything
  ::  held was cleared) and on a recheck of ourselves with no record yet
  ::
  ?.  ?|  ?=(%api-base -.a)
          &(?=(%recheck -.a) =(who.a our.bowl))
      ==
    [caz state]
  ?:  (~(has by ids.state) our.bowl)  [caz state]
  =^  cuz  state  own-check
  [(weld caz cuz) state]
::
::  --- arvo signs
::
++  wire-ids
  |=  p=path
  ^-  (unit [jid=@ud pid=@ud try=@ud])
  ?.  ?=([@ @ @ ~] p)  ~
  =/  a  (slaw %ud i.p)
  =/  b  (slaw %ud i.t.p)
  =/  c  (slaw %ud i.t.t.p)
  ?.  &(?=(^ a) ?=(^ b) ?=(^ c))  ~
  `[u.a u.b u.c]
++  arvo
  |=  [=wire sign=sign-arvo]
  ^-  (quip card _state)
  ?+    wire  `state
      [%f @ @ @ ~]
    ?.  ?=([%iris %http-response *] sign)  `state
    =/  w  (wire-ids t.wire)
    ?~  w  `state
    ::  %progress is not an answer: the request stays open and the deadline
    ::  timer stays armed
    ::
    =/  fet  (read-response pid.u.w client-response.sign)
    ?~  fet  `state
    (take:xc jid.u.w pid.u.w try.u.w u.fet)
  ::
      [%t @ @ @ ~]
    ?.  ?=([%behn %wake *] sign)  `state
    =/  w  (wire-ids t.wire)
    ?~  w  `state
    (expire:xc u.w)
  ::
      [%tick @ ~]
    ?.  ?=([%behn %wake *] sign)  `state
    =/  da  (slaw %da i.t.wire)
    ?.  &(?=(^ da) =(da tick.state))  `state
    =^  caz  state  sweep:xc
    ::  self-heal: an idempotent repeat if jael is not watching
    ::
    [?:(reg caz [anex-card:x-core caz]) state]
  ==
::
::  --- json
::
++  own-json
  ^-  json
  =/  ox  own-x
  %:  own-json:x-json
    our.bowl
    (nym-of our.bowl)
    ?~(ox ~ `[root.kno.u.ox tip.kno.u.ox])
    (~(get by ids.state) our.bowl)
    mine.state
    ?~(ox ~ (lyfe our.bowl))
    ?~(ox ~ (ryft our.bowl))
  ==
++  peer-json
  |=  who=@p
  ^-  json
  =/  i  (~(get by ids.state) who)
  ?~  i  ~
  (ident-json:x-json who u.i (~(has in (checking:x-json state)) who))
++  add-json
  |=  tip=@ud
  ^-  json
  ?.  &((gte tip 1) (lte tip max-id))  ~
  =/  l=(list added)  adds.state
  |-  ^-  json
  ?~  l  ~
  ?:  =(tip tip.i.l)  (add-json:x-json i.l)
  $(l t.l)
::
::  --- http (CONTRACT 4.5)
::
++  heads
  ^-  (list [key=@t value=@t])
  :~  ['cache-control' 'no-store']
      ['x-content-type-options' 'nosniff']
      ['referrer-policy' 'no-referrer']
  ==
++  csp
  ^-  [key=@t value=@t]
  :-  'content-security-policy'
  %-  crip
  ;:  weld
    "default-src 'none'; script-src 'self'; style-src 'self'; "
    "connect-src 'self'; img-src 'self' data:; base-uri 'none'; "
    "form-action 'none'"
  ==
++  header
  |=  [hed=(list [key=@t value=@t]) key=@t]
  ^-  (unit @t)
  ?~  hed  ~
  ?:  =(key (crip (cass (trip key.i.hed))))  `value.i.hed
  $(hed t.hed)
++  give-json
  |=  [eid=@ta sas=@ud jon=json]
  ^-  (list card)
  (response:schooner eid sas heads [%json jon])
++  give-err
  |=  [eid=@ta sas=@ud tag=@t]
  ^-  (list card)
  (give-json eid sas (pairs:enjs:format ~[['ok' b+|] ['err' s+tag]]))
++  give-ok
  |=  [eid=@ta sas=@ud]
  ^-  (list card)
  (give-json eid sas (pairs:enjs:format ~[['ok' b+&]]))
++  http
  |=  [eid=@ta req=inbound-request:eyre]
  ^-  (quip card _state)
  =/  lin  (parse-request-line:server url.request.req)
  =/  site=(list @t)  site.lin
  =/  ext=(unit @ta)  ext.lin
  =/  get=?   =(%'GET' method.request.req)
  =/  auth=?  authenticated.req
  ?.  ?=([%apps %x *] site)  [(give-err eid 404 'not-found') state]
  =/  rest=(list @t)  t.t.site
  ::  the page, at /apps/x and /apps/x/
  ::
  ?:  &(?=(~ ext) |(?=(~ rest) ?=([%$ ~] rest)))
    ?.  get  [(give-err eid 405 'method') state]
    ?.  auth
      [(response:schooner eid 307 heads [%login-redirect '/apps/x']) state]
    [(response:schooner eid 200 (snoc heads csp) [%html index]) state]
  ::  static files: served without a session (the login redirect needs them
  ::  to be cacheable by nobody and readable by anybody)
  ::
  ?:  &(?=([%app ~] rest) =(`%js ext))
    ?.  get  [(give-err eid 405 'method') state]
    [(response:schooner eid 200 heads [%text-javascript appjs]) state]
  ?:  &(?=([%style ~] rest) =(`%css ext))
    ?.  get  [(give-err eid 405 'method') state]
    [(response:schooner eid 200 heads [%text-css style]) state]
  ?.  &(?=([%api @ ~] rest) ?=(~ ext))
    [(give-err eid 404 'not-found') state]
  =/  nam=@t  i.t.rest
  ?:  =('state' nam)
    ?.  get  [(give-err eid 405 'method') state]
    ?.  auth  [(give-err eid 401 'auth') state]
    :_  state
    %^  give-json  eid  200
    (state-json:x-json env state own-json `(scot %uv csrf.state))
  ?.  ?=(?(%add %recheck %forget %block %unblock %config) nam)
    [(give-err eid 404 'not-found') state]
  ?.  =(%'POST' method.request.req)  [(give-err eid 405 'method') state]
  ::  every change: session, csrf token, json content type, small body
  ::
  ?.  auth  [(give-err eid 401 'auth') state]
  =/  hed  header-list.request.req
  ?.  =(`(scot %uv csrf.state) (header hed 'x-csrf-token'))
    [(give-err eid 403 'csrf') state]
  =/  typ  (header hed 'content-type')
  ?.  &(?=(^ typ) =('application/json' (end [3 16] u.typ)))
    [(give-err eid 415 'content-type') state]
  =/  bod  body.request.req
  ?:  &(?=(^ bod) (gth p.u.bod max-post:x-core))
    [(give-err eid 413 'too-large') state]
  =/  jon=(unit json)  ?~(bod ~ (de:json:html q.u.bod))
  ?~  jon  [(give-err eid 400 'bad-json') state]
  ?.  ?=([%o *] u.jon)  [(give-err eid 400 'bad-json') state]
  ?-    nam
      %add
    =/  tip  (de-add:x-json u.jon)
    ?~  tip  [(give-err eid 400 'bad-id') state]
    =^  caz  state  (do-act [%add u.tip])
    [(weld (give-ok eid 202) caz) state]
  ::
      %config
    =/  secs  (de-config:x-json u.jon)
    ?~  secs  [(give-err eid 400 'bad-json') state]
    =^  caz  state  (do-act [%refresh u.secs])
    [(weld (give-ok eid 200) caz) state]
  ::
      ?(%recheck %forget %block %unblock)
    =/  who  (de-ship:x-json u.jon)
    ?~  who  [(give-err eid 400 'bad-ship') state]
    =/  a=action
      ?-  nam
        %recheck  [%recheck u.who]
        %forget   [%forget u.who]
        %block    [%block u.who]
        %unblock  [%unblock u.who]
      ==
    =^  caz  state  (do-act a)
    [(weld (give-ok eid 200) caz) state]
  ==
--
