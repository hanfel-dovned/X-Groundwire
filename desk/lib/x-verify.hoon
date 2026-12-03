::  lib/x-verify.hoon: the chain walk and the fork rule.  pure, total.  SPEC 6, 7.1.
::
/-  *x
/+  *x-codec, *x-post
|%
::  +known: what a claimed pass fixes before anything is fetched
::
+$  known  [ugn=@ cry=@ dat=@ root=@ud tip=@ud nym=@t]
::  +check-claim: every check on [who pass] that needs no network.  SPEC 6.1
::
++  check-claim
  |=  [cla=claim nym-of=$-(@p (unit @t))]
  ^-  (each known flaw)
  ?~  sp=(split-pass pas.cla)  |+%pass
  ?~  dt=(parse-dat dat.u.sp)  |+%dat
  ?.  =(kelvin kel.u.dt)  |+%kelvin
  ?.  &((star-ok who.cla) =(`who.cla (fig ugn.u.sp dat.u.sp)))  |+%name
  ?.  &((gth xtr.u.sp id.u.dt) (lte xtr.u.sp max-id))  |+%xtr
  ?~  nym=(nym-of who.cla)  |+%nym
  &+[ugn.u.sp cry.u.sp dat.u.sp id.u.dt xtr.u.sp u.nym]
::  +walk: .pos is every post fetched so far, TIP FIRST.
::    |+flaw       the chain is invalid
::    &+[%| id]    fetch .id next (the parent of the last post)
::    &+[%& proof] complete and valid
::
++  walk
  |=  [cla=(unit claim) pos=(list post) nym-of=$-(@p (unit @t)) test=?]
  ^-  (each (each proof @ud) flaw)
  ?:  |(?=(~ pos) (gth (lent pos) +(max-events)))  |+%count
  =/  pre=(each (unit known) flaw)
    ?~  cla  &+~
    =/  k  (check-claim u.cla nym-of)
    ?:  ?=(%| -.k)  |+p.k
    ?.  =(id.i.pos tip.p.k)  |+%event-id
    &+`p.k
  ?:  ?=(%| -.pre)  |+p.pre
  =/  kno  p.pre
  =/  tip=post  i.pos
  =|  evs=(list event)                          ::  accumulates root-first
  =|  ids=(list @ud)
  =|  tev=(unit event)                          ::  the tip's event
  =|  prev=(unit post)
  =/  until=@ud  0
  =/  i=@ud  0
  =/  rest=(list post)  pos
  |-  ^-  (each (each proof @ud) flaw)
  ?~  rest  |+%count
  =/  q=post  i.rest
  ?.  =(author.tip author.q)  |+%author
  ?:  edited.q  |+%edited
  ?.  |(?=(~ prev) =(parent.u.prev `id.q))  |+%link
  =.  until  (max until until.q)
  ?~  parent.q
    ::  the root
    ?^  t.rest  |+%link
    ?~  tev  |+%no-event
    ?.  (has-groundwire text.q)  |+%root-text
    ?.  |(?=(~ kno) =(id.q root.u.kno))  |+%root-id
    =/  es=(list event)  evs                    ::  narrow a copy, never the loop variable
    ?~  es  |+%no-event
    ?.  =(%spawn op.i.es)  |+%op
    ?:  (lien t.es |=(e=event =(%spawn op.e)))  |+%op
    =/  made=(unit [who=@p pas=@])
      ?^  cla  cla
      =/  dat  (make-dat kelvin id.q)
      ?~  who=(fig ugn.data.u.tev dat)  ~
      `[u.who (make-pass ugn.data.u.tev cry.data.u.tev dat id.tip)]
    ?~  made  |+%name
    ?.  (star-ok who.u.made)  |+%name
    ?.  |(?=(^ cla) =(`nym.u.tev (nym-of who.u.made)))  |+%nym
    =/  life=@ud  (lent evs)
    =/  rift=@ud  (lent (skim evs |=(e=event =(%breach op.e))))
    =/  fef  fief.data.u.tev
    =/  pon=point
      :*  rift  life  (my [life [2 pas.u.made]] ~)
          ?~(fef ~ `who.u.made)
          ?~(fef ~ `[%if ip.u.fef port.u.fef])
      ==
    :+  %&  %&
    :*  who.u.made  pas.u.made  ?^(kno nym.u.kno nym.u.tev)  pon
        author.q  handle.q  name.q
        id.q  id.tip  ids  replies.tip  until  created.q
    ==
  ::  an event
  ?:  (gth +(i) max-events)  |+%count
  ?~  ev=(parse-event text.q)  |+%text
  ?.  =(nym.u.ev ?^(kno nym.u.kno ?~(tev nym.u.ev nym.u.tev)))  |+%nym
  ?.  =(ugn.data.u.ev ?^(kno ugn.u.kno ?~(tev ugn.data.u.ev ugn.data.u.tev)))  |+%ugn
  ?.  |(?=(^ tev) ?=(~ kno) =(cry.data.u.ev cry.u.kno))  |+%cry
  ?.  ?|  ?=(^ tev)
          ?=(~ fief.data.u.ev)
          (fief-ok ip.u.fief.data.u.ev port.u.fief.data.u.ev test)
      ==
    |+%fief
  ?.  (lth u.parent.q id.q)  |+%order
  ?.  |(?=(~ kno) (gte u.parent.q root.u.kno))  |+%root-id
  ?~  t.rest  &+|+u.parent.q
  %=  $
    rest   t.rest
    prev   `q
    i      +(i)
    evs    [u.ev evs]
    ids    [id.q ids]
    tev    ?~(tev ev tev)
  ==
::  +relate: the fork rule (SPEC 7.1).  .pin and .new are the event ids of two
::  valid chains of ONE comet (same root, same author), event 1 first.  where
::  they first differ the two posts are replies to the same parent, and the
::  earlier reply (the lower id) is the canonical one.  total
::
++  relate
  |=  [pin=(list @ud) new=(list @ud)]
  ^-  relation
  ?~  pin  ?~(new %same %ahead)
  ?~  new  %behind
  ?:  =(i.pin i.new)  $(pin t.pin, new t.new)
  ?:((lth i.new i.pin) %win %lose)
--
