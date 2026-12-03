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
      author=@ud  handle=@t  name=@t            ::  of the ROOT post, as fetched (display only)
      root=@ud  tip=@ud
      chain=(list @ud)                          ::  event ids, event 1 first: the pin (SPEC 7)
      replies=@ud                               ::  the tip's reply count: information, never a rule
      until=@ud                                 ::  latest edit deadline in the chain, unix ms
      created=@t                                ::  the root's created_at (display only)
  ==
+$  flaw
  $?  %count  %pass  %dat  %kelvin  %name  %xtr  %nym  %event-id
      %author  %edited  %link  %no-event  %root-text  %root-id
      %text  %ugn  %cry  %fief  %order  %op
  ==
::  $relation: how a shown event chain stands to the pinned one (SPEC 7.1)
::
+$  relation
  $?  %same                                     ::  identical
      %ahead                                    ::  the pin is a proper prefix of it: newer events
      %behind                                   ::  it is a proper prefix of the pin: a stale claim
      %win                                      ::  fork, and its branch is the earlier reply
      %lose                                     ::  fork, and its branch is the later reply
  ==
::  --- agent
+$  source   ?(%packet %manual %own %refresh)
+$  subject  $%([%ship who=@p pas=@] [%tip tip=@ud])
+$  job
  $:  =subject  =source
      got=(list post)                           ::  fetched so far, TIP FIRST
      out=(unit [pid=@ud try=@ud due=@da])      ::  the one fetch in flight
      canary=(unit @tas)                        ::  set: .out is the canary fetch; the tag the job ends with
      born=@da
  ==
+$  status   ?(%verified %stale %forgot)
+$  ident
  $:  =proof  =status  =source
      attested=?                                ::  a signed attestation for exactly this pass came through jael
      first=@da                                 ::  first verified
      checked=@da                               ::  last time the pinned chain verified
      tried=@da                                 ::  last attempt, whatever its result
      due=@da
      strikes=@ud                               ::  durable-evidence counter
      sick=(unit [first=@da last=@da])          ::  times of the first and the latest strike
      rival=(unit @ud)                          ::  tip of a losing fork branch we have seen
      why=(unit @tas)                           ::  last refresh failure, display only
  ==
+$  chill    [until=@da tries=@ud why=@tas tip=@ud]
+$  added    [tip=@ud at=@da res=(unit (each @p @tas))]
+$  action
  $%  [%add tip=@ud]
      [%recheck who=@p]
      [%forget who=@p]
      [%block who=@p]
      [%unblock who=@p]
      [%refresh secs=@ud]
      [%api-base url=@t]
  ==
+$  state-1
  $:  %1
      next=@ud                                  ::  job counter
      jobs=(map @ud job)
      queue=(list [=subject =source])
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
      base=@t                                   ::  '' = the real endpoint; else test mode
  ==
::  --- state-0, kept ONLY so that +on-load can read and migrate it (SPEC 7).
::      these four molds are frozen: they must stay exactly what the first
::      release saved.  nothing but the migration may use them
::
+$  proof-0
  $:  who=@p  pas=@  nym=@t  =point
      author=@ud  handle=@t  name=@t
      root=@ud  tip=@ud
      chain=(list @ud)
      replies=@ud
      until=@ud
  ==
+$  job-0
  $:  =subject  =source
      accept=?
      got=(list post)
      out=(unit [pid=@ud try=@ud due=@da])
      canary=(unit @tas)
      born=@da
  ==
+$  ident-0
  $:  proof=proof-0  =status  =source
      attested=?
      accepted=?
      loose=?
      first=@da  checked=@da  due=@da
      strikes=@ud
      sick=(unit [first=@da last=@da])
      rival=(unit @ud)
      why=(unit @tas)
  ==
+$  state-0
  $:  %0
      next=@ud
      jobs=(map @ud job-0)
      queue=(list [=subject =source accept=?])
      ids=(map @p ident-0)
      cold=(map @p chill)
      adds=(list added)
      block=(set @p)
      bucket=[tokens=@ud at=@da]
      bad=@ud
      halt=(unit @da)
      tick=(unit @da)
      mine=(unit @tas)
      csrf=@uv
      refresh=@dr
      strict=?
      base=@t
  ==
+$  versioned-state  $%(state-0 state-1)
--
