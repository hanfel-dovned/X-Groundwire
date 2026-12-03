::  tests/kernel.hoon: pin the local mirrors of sur/x to the kernel's own molds.
::
::    sur/x mirrors $verdict, $anew-response, $stale-notice, $point and $fief
::    of the release lull so that the libraries build with no pki-domain
::    kernel (an eval binary's ivory pill has none).  jael reads our facts
::    with ;; from the raw noun, so what matters is that every noun we give
::    fits jael's mold UNCHANGED.  this file only means something on the
::    groundwire release kernel; on any other kernel it does not build.
::
/-  x
/+  *test, x-core
|%
++  who  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
++  pas  0xdead.beef.0063
::  +bare: a point with no fief and no sponsor (SPEC 6.4)
::
++  bare
  ^-  point:x
  [0 1 (my [1 [2 pas]] ~) ~ ~]
::  +full: a point with a fief, sponsor self
::
++  full
  ^-  point:x
  [1 3 (my [3 [2 pas]] ~) `who `[%if .203.0.113.7 31.337]]
::  +same: .non fits .mol and comes back as the identical noun
::
++  same
  |*  [mol=mold non=*]
  =/  got  (mole |.(;;(mol non)))
  ;:  weld
    (expect-eq !>(&) !>(?=(^ got)))
    (expect-eq !>(`*`non) !>(`*`(need got)))
  ==
++  card-noun
  |=  car=card:agent:gall
  ^-  *
  ?>  ?=([%give %fact *] car)
  q.q.cage.p.car
++  test-verdict
  ;:  weld
    (same verdict:jael `verdict:x`[%x who `bare])
    (same verdict:jael `verdict:x`[%x who `full])
    (same verdict:jael (card-noun (verdict-card:x-core who bare)))
    (same verdict:jael (card-noun (verdict-card:x-core who full)))
    ::  and the point is the kernel's point
    ::
    (same point:jael `point:x`bare)
    (same point:jael `point:x`full)
    %+  expect-eq  !>(`(unit [dom=@tas =ship res=(unit point:x)])``[%x who `full])
    !>((mole |.(;;([dom=@tas =ship res=(unit point:x)] (card-noun (verdict-card:x-core who full))))))
  ==
++  test-jael-fief-scry
  ::  the agent reads the fief jael holds from jael's /fief scry as
  ::  (map @p fief:x).  arvo answers a scry only when the type jael produces
  ::  nests in the type asked for
  ::
  ;:  weld
    %+  expect-eq  !>(&)
    !>((~(nest ut -:!>(*(map @p fief:x))) | -:!>(*(map ship fief))))
    ::  a held fief put back into a point is still the kernel's point
    ::
    (same point:jael (give-point:x-core who bare `[%if .203.0.113.7 31.337]))
    %+  expect-eq
      !>(`point:x`[0 1 (my [1 [2 pas]] ~) `who `[%if .203.0.113.7 31.337]])
    !>((give-point:x-core who bare `[%if .203.0.113.7 31.337]))
  ==
++  test-verdict-teeth
  ::  a noun that is not a verdict does not fit (the check above can fail)
  ::
  ;:  weld
    (expect-eq !>(~) !>((mole |.(;;(verdict:jael [%x who `[0 1 5 ~ ~]])))))
    (expect-eq !>(~) !>((mole |.(;;(verdict:jael [%x who `[0 1 ~ ~ `[%ip 1 2]]])))))
  ==
++  test-stale-notice
  ;:  weld
    (same stale-notice:jael `stale-notice:x`[%x who])
    (same stale-notice:jael (card-noun (stale-card:x-core who)))
  ==
++  test-anew-response
  ;:  weld
    (same anew-response:jael `anew-response:x`[%x pas])
    (same anew-response:jael (card-noun (anew-card:x-core pas)))
  ==
++  test-fact-marks
  ::  jael dispatches on the mark; any other mark is cast to udiffs
  ::
  =/  mar
    |=  car=card:agent:gall
    ^-  [(list path) @tas]
    ?>  ?=([%give %fact *] car)
    [paths.p.car p.cage.p.car]
  ;:  weld
    (expect-eq !>([~[/writs] %verdict]) !>((mar (verdict-card:x-core who bare))))
    (expect-eq !>([~[/writs] %stale-notice]) !>((mar (stale-card:x-core who))))
    (expect-eq !>([~[/writs] %anew-response]) !>((mar (anew-card:x-core pas))))
  ==
++  test-jael-tasks
  ;:  weld
    (same task:jael [%anex /writs])
    (same task:jael [%ruin (silt ~[~zod])])
    (same task:jael [%ruin (silt ~[who])])
  ==
++  test-anex-card
  ::  the typed card builds here (it is a nest-fail without the pki-domain
  ::  lull) and is the noun lib/x-core makes with +!<
  ::
  =/  typed=card:agent:gall  [%pass /anex %arvo %j %anex /writs]
  ;:  weld
    (expect-eq !>(`*`[%pass /anex %arvo %j %anex /writs]) !>(`*`anex-card:x-core))
    (expect-eq !>(`*`typed) !>(`*`anex-card:x-core))
  ==
++  test-ruin-card
  =/  typed=card:agent:gall  [%pass /ruin %arvo %j %ruin (silt ~[who])]
  (expect-eq !>(`*`typed) !>(`*`(ruin-card:x-core who)))
++  test-jael-poke
  ::  what jael sends (+poke-watch: a %noun vase typed *), read our way
  ::
  ;:  weld
    %+  expect-eq  !>(`jael-poke:x`[%jael-writ %x who pas])
    !>(;;(jael-poke:x `*`[%jael-writ %x who pas]))
    %+  expect-eq  !>(`jael-poke:x`[%jael-anew %x])
    !>(;;(jael-poke:x `*`[%jael-anew %x]))
  ==
--
