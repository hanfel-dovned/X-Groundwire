::  sur/x.hoon: every mold of the %x desk
::
|%
::  --- X side
+$  post
  $:  id=@ud                                    ::  id_str
      author=@ud                                ::  user.id_str
      handle=@t                                 ::  user.screen_name (display only)
      name=@t                                   ::  user.name (display only)
      text=@t                                   ::  text, verbatim
      parent=(unit @ud)                         ::  in_reply_to_status_id_str
      edited=?                                  ::  SPEC 5.3
      replies=@ud                               ::  conversation_count
      until=@ud                                 ::  editable_until_msecs (unix ms), 0 if absent
      created=@t                                ::  created_at (display only)
  ==
+$  fetched
  $%  [%post =post]                             ::  usable
      [%gone why=@tas]                          ::  404 or tombstone: not there now
      [%junk why=@tas]                          ::  200 we cannot use; never evidence
      [%retry why=@tas]                         ::  transport or status; never evidence
  ==
+$  op     ?(%spawn %rekey %breach)
+$  data   [ugn=@ cry=@ fief=(unit [ip=@if port=@ud])]
+$  event  [=op nym=@t =data]
::  --- kernel side: local mirrors of release lull (verdict, anew-response,
::      stale-notice, point, fief).  tests/kernel.hoon pins them to the kernel.
+$  fief
  $%  [%turf p=(list (list @t)) q=@ud]
      [%if p=@if q=@ud]
      [%is p=@is q=@ud]
  ==
+$  point
  $:  rift=@ud  life=@ud
      keys=(map @ud [crypto-suite=@ud pass=@])
      sponsor=(unit @p)
      fief=(unit fief)
  ==
+$  verdict        [dom=@tas =ship res=(unit point)]
+$  anew-response  [dom=@tas pass=@]
+$  stale-notice   [dom=@tas =ship]
+$  jael-poke
  $%  [%jael-writ dom=@tas who=@p pass=@]
      [%jael-anew dom=@tas]
  ==
::  --- verifier
+$  claim  [who=@p pas=@]
+$  proof
  $:  who=@p  pas=@  nym=@t  =point
      author=@ud  handle=@t  name=@t
      root=@ud  tip=@ud
      chain=(list @ud)                          ::  event ids, event 1 first
      replies=@ud                               ::  the tip's reply count
      until=@ud                                 ::  latest edit deadline in the chain, unix ms
  ==
+$  flaw
  $?  %count  %pass  %dat  %kelvin  %name  %xtr  %nym  %event-id
      %author  %edited  %link  %no-event  %root-text  %root-id
      %text  %ugn  %cry  %fief  %order  %op
  ==
::  --- agent
+$  source   ?(%packet %manual %own %refresh)
+$  subject  $%([%ship who=@p pas=@] [%tip tip=@ud])
+$  job
  $:  =subject  =source
      accept=?                                  ::  operator accepted a tip with replies
      got=(list post)                           ::  fetched so far, TIP FIRST
      out=(unit [pid=@ud try=@ud due=@da])      ::  the one fetch in flight
      canary=(unit @tas)                        ::  set: .out is the canary fetch; the tag the job ends with
      born=@da
  ==
+$  status   ?(%verified %stale %forgot)
+$  ident
  $:  =proof  =status  =source
      attested=?                                ::  a signed attestation for exactly this pass came through jael
      accepted=?                                ::  settled by the operator, not by a zero reply count
      loose=?                                   ::  installed over a tip with replies, no operator accept
      first=@da  checked=@da  due=@da
      strikes=@ud                               ::  durable-evidence counter
      sick=(unit [first=@da last=@da])          ::  times of the first and the latest strike
      rival=(unit @ud)                          ::  a competing tip we refused
      why=(unit @tas)                           ::  last refresh failure, display only
  ==
+$  chill    [until=@da tries=@ud why=@tas tip=@ud]
+$  added    [tip=@ud at=@da res=(unit (each @p @tas))]
+$  action
  $%  [%add tip=@ud accept=?]
      [%recheck who=@p]
      [%accept who=@p]
      [%forget who=@p]
      [%block who=@p]
      [%unblock who=@p]
      [%refresh secs=@ud]
      [%strict on=?]
      [%api-base url=@t]
  ==
+$  state-0
  $:  %0
      next=@ud                                  ::  job counter
      jobs=(map @ud job)
      queue=(list [=subject =source accept=?])
      ids=(map @p ident)
      cold=(map @p chill)
      adds=(list added)                         ::  newest first
      block=(set @p)
      bucket=[tokens=@ud at=@da]
      bad=@ud                                   ::  consecutive failed canary fetches
      halt=(unit @da)                           ::  circuit breaker open until
      tick=(unit @da)                           ::  armed refresh timer
      mine=(unit @tas)                          ::  last failure of our own chain check
      csrf=@uv
      refresh=@dr
      strict=?                                  ::  V8 fails closed.  +on-init pins it to | (the bunt is &)
      base=@t                                   ::  '' = the real endpoint; else test mode
  ==
+$  versioned-state  $%(state-0)
--
