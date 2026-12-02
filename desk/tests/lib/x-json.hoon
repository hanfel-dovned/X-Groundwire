::  tests/lib/x-json.hoon: the UI API shapes of CONTRACT 4.6 and the POST decoders
::
/-  *x
/+  *test, x-json
|%
++  who   `@p`0xdb33.1657.ab35.02f7.e741.51e5.98c3.a7f2
++  whos  '~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud'
++  t0    ~2026.12.1..12.00.00
++  s0    1.796.126.400                       ::  t0 in unix seconds
++  nym   '.resides.inscribed'
++  jon   |=(t=@t (need (de:json:html t)))
++  prf
  ^-  proof
  :*  who  0xabc  nym
      [0 1 (my [1 [2 0xabc]] ~) `who `[%if .203.0.113.7 31.337]]
      42  'alice'  'Alice'
      2.000.000.000.000.000.000  2.000.000.000.000.000.111
      ~[2.000.000.000.000.000.111]
      3  1.796.036.723.000
  ==
++  ide
  ^-  ident
  :*  prf  %verified  %packet
      attested=&  accepted=|  loose=|
      first=t0  checked=(add t0 ~h1)  due=(add t0 ~d1)
      strikes=0  sick=~  rival=~  why=~
  ==
++  env
  ^-  env:x-json
  [(add t0 ~s5) ~zod 0v0 & |=(@p ~) |=(@p ~) |=(@p ~)]
++  sta
  ^-  state-0
  :*  %0  next=7
      jobs=(my [3 `job`[[%ship who 0xabc] %refresh | ~ `[5 1 t0] ~ t0]] ~)
      queue=~[[[%tip 99] %manual &]]
      ids=(my [who ide] [~zod ide] ~)
      cold=(my [~marzod `chill`[(add t0 ~m2) 2 %unsettled 2.000.000.000.000.000.111]] ~)
      adds=~[[5 t0 ~] [6 t0 `&+who] [7 t0 `|+%edited]]
      block=(silt ~[~nec ~bud])
      bucket=[60 t0]  bad=0  halt=~  tick=~  mine=~
      csrf=0v1a.2b3c4  refresh=~d1  strict=|  base=''
  ==
::
++  test-ident-json
  %+  expect-eq
    !>  %-  jon
    %-  crip
    ;:  weld
      "\{\"ship\":\"{(trip whos)}\",\"nym\":\".resides.inscribed\",\"status\":\"verified\","
      "\"attested\":true,\"accepted\":false,\"loose\":false,\"source\":\"packet\",\"checking\":true,"
      "\"x\":\{\"id\":\"42\",\"handle\":\"alice\",\"name\":\"Alice\"},"
      "\"root\":\"2000000000000000000\",\"tip\":\"2000000000000000111\",\"chain\":[\"2000000000000000111\"],"
      "\"life\":1,\"rift\":0,\"fief\":\"203.0.113.7:31337\",\"replies\":3,"
      "\"first\":1796126400,\"checked\":1796130000,\"due\":1796212800,"
      "\"strikes\":0,\"rival\":null,\"why\":null}"
    ==
  !>((ident-json:x-json who ide &))
++  test-ident-json-variants
  =/  i  ide
  =/  g  |=([j=json k=@t] ?.(?=([%o *] j) ~ (~(get by p.j) k)))
  ;:  weld
    %+  expect-eq  !>(`(unit json)`[~ ~])
    !>((g (ident-json:x-json who i(fief.point.proof ~) |) 'fief'))
    %+  expect-eq  !>(`(unit json)`[~ ~])
    !>((g (ident-json:x-json who i(fief.point.proof `[%turf ~ 1]) |) 'fief'))
    %+  expect-eq  !>(`(unit json)``s+'5')
    !>((g (ident-json:x-json who i(rival `5) |) 'rival'))
    %+  expect-eq  !>(`(unit json)``s+'gone')
    !>((g (ident-json:x-json who i(why `%gone) |) 'why'))
    %+  expect-eq  !>(`(unit json)``s+'stale')
    !>((g (ident-json:x-json who i(status %stale) |) 'status'))
    %+  expect-eq  !>(`(unit json)``b+|)
    !>((g (ident-json:x-json who i |) 'checking'))
    ::  ids are strings even at 2^63-1; a date before 1970 does not crash
    %+  expect-eq  !>(`(unit json)``s+'9223372036854775807')
    !>((g (ident-json:x-json who i(tip.proof (dec (bex 63))) |) 'tip'))
    %+  expect-eq  !>(`(unit json)``n+'0')
    !>((g (ident-json:x-json who i(first `@da`0) |) 'first'))
  ==
++  test-add-json
  ;:  weld
    %+  expect-eq
      !>((jon '{"tip":"5","at":1796126400,"state":"pending","ship":null,"why":null}'))
    !>((add-json:x-json [5 t0 ~]))
    %+  expect-eq
      !>((jon (rap 3 ~['{"tip":"6","at":1796126400,"state":"verified","ship":"' whos '","why":null}'])))
    !>((add-json:x-json [6 t0 `&+who]))
    %+  expect-eq
      !>((jon '{"tip":"7","at":1796126400,"state":"failed","ship":null,"why":"edited"}'))
    !>((add-json:x-json [7 t0 `|+%edited]))
  ==
++  test-cold-json
  %+  expect-eq
    !>((jon '{"ship":"~marzod","why":"unsettled","tries":2,"until":1796126520,"tip":"2000000000000000111"}'))
  !>((cold-json:x-json ~marzod [(add t0 ~m2) 2 %unsettled 2.000.000.000.000.000.111]))
++  test-own-json
  =/  i  ide                                  ::  an arm cannot be edited in place
  ;:  weld
    %+  expect-eq
      !>  %-  jon
      '{"ship":"~zod","x":false,"state":"none","why":null,"life":null,"rift":null,"jael_life":null,"jael_rift":null,"match":null,"replies":null}'
    !>((own-json:x-json ~zod | `ide `%gone `1 `0))
    %+  expect-eq
      !>  %-  jon
      (rap 3 ~['{"ship":"' whos '","x":true,"state":"pending","why":null,"life":null,"rift":null,"jael_life":1,"jael_rift":0,"match":null,"replies":null}'])
    !>((own-json:x-json who & ~ ~ `1 `0))
    %+  expect-eq
      !>  %-  jon
      (rap 3 ~['{"ship":"' whos '","x":true,"state":"verified","why":null,"life":1,"rift":0,"jael_life":1,"jael_rift":0,"match":true,"replies":3}'])
    !>((own-json:x-json who & `ide ~ `1 `0))
    ::  jael disagrees about the life: match is false
    %+  expect-eq
      !>  %-  jon
      (rap 3 ~['{"ship":"' whos '","x":true,"state":"verified","why":null,"life":1,"rift":0,"jael_life":2,"jael_rift":0,"match":false,"replies":3}'])
    !>((own-json:x-json who & `ide ~ `2 `0))
    ::  jael does not know: match is false
    %+  expect-eq
      !>  %-  jon
      (rap 3 ~['{"ship":"' whos '","x":true,"state":"verified","why":null,"life":1,"rift":0,"jael_life":null,"jael_rift":null,"match":false,"replies":3}'])
    !>((own-json:x-json who & `ide ~ ~ ~))
    ::  failures: .mine first, then the record's why, then a status that is not %verified
    %+  expect-eq
      !>  %-  jon
      (rap 3 ~['{"ship":"' whos '","x":true,"state":"failed","why":"gone","life":null,"rift":null,"jael_life":1,"jael_rift":0,"match":null,"replies":null}'])
    !>((own-json:x-json who & ~ `%gone `1 `0))
    %+  expect-eq
      !>  %-  jon
      (rap 3 ~['{"ship":"' whos '","x":true,"state":"failed","why":"edited","life":1,"rift":0,"jael_life":1,"jael_rift":0,"match":true,"replies":3}'])
    !>((own-json:x-json who & `i(why `%edited) ~ `1 `0))
    %+  expect-eq
      !>  %-  jon
      (rap 3 ~['{"ship":"' whos '","x":true,"state":"failed","why":"stale","life":1,"rift":0,"jael_life":1,"jael_rift":0,"match":true,"replies":3}'])
    !>((own-json:x-json who & `i(status %stale) ~ `1 `0))
  ==
++  test-state-json
  =/  own=json  (own-json:x-json ~zod | ~ ~ ~ ~)
  =/  j  (state-json:x-json env sta own `'0v1a.2b3c4')
  =/  g  |=(k=@t ?.(?=([%o *] j) ~ (~(get by p.j) k)))
  ;:  weld
    (expect-eq !>(`(unit json)``s+'~zod') !>((g 'our')))
    (expect-eq !>(`(unit json)``n+'1796126405') !>((g 'now')))
    (expect-eq !>(`(unit json)``b+&) !>((g 'registered')))
    (expect-eq !>(`(unit json)``b+|) !>((g 'test')))
    (expect-eq !>(`(unit json)``s+'') !>((g 'base')))
    (expect-eq !>(`(unit json)`[~ ~]) !>((g 'halt')))
    (expect-eq !>(`(unit json)``n+'86400') !>((g 'refresh')))
    (expect-eq !>(`(unit json)``b+|) !>((g 'strict')))
    (expect-eq !>(`(unit json)``(jon '{"jobs":1,"queued":1}')) !>((g 'busy')))
    (expect-eq !>(`(unit json)``s+'0v1a.2b3c4') !>((g 'csrf')))
    (expect-eq !>(`(unit json)``own) !>((g 'own')))
    ::  our own ship (~zod here) is not in "ids"; the other record is being checked
    (expect-eq !>(`(unit json)``a+~[(ident-json:x-json who ide &)]) !>((g 'ids')))
    %+  expect-eq
      !>(`(unit json)``(jon '[{"ship":"~marzod","why":"unsettled","tries":2,"until":1796126520,"tip":"2000000000000000111"}]'))
    !>((g 'cold'))
    %+  expect-eq
      !>(`(unit json)``a+~[(add-json:x-json [5 t0 ~]) (add-json:x-json [6 t0 `&+who]) (add-json:x-json [7 t0 `|+%edited])])
    !>((g 'adds'))
    (expect-eq !>(`(unit json)``(jon '["~nec","~bud"]')) !>((g 'block')))
    (expect-eq !>(15) !>(?.(?=([%o *] j) 0 ~(wyt by p.j))))
  ==
++  test-state-json-flags
  =/  own=json  ~
  =/  g  |=([j=json k=@t] ?.(?=([%o *] j) ~ (~(get by p.j) k)))
  =/  e  env
  =/  s  sta
  ;:  weld
    ::  the scry form has no csrf key at all
    (expect-eq !>(`(unit json)`~) !>((g (state-json:x-json env sta own ~) 'csrf')))
    (expect-eq !>(`(unit json)``b+&) !>((g (state-json:x-json env s(strict &) own ~) 'strict')))
    (expect-eq !>(`(unit json)``b+&) !>((g (state-json:x-json env s(base 'http://127.0.0.1:8787') own ~) 'test')))
    (expect-eq !>(`(unit json)``s+'http://127.0.0.1:8787') !>((g (state-json:x-json env s(base 'http://127.0.0.1:8787') own ~) 'base')))
    (expect-eq !>(`(unit json)``n+'1796130000') !>((g (state-json:x-json env s(halt `(add t0 ~h1)) own ~) 'halt')))
    (expect-eq !>(`(unit json)``n+'3600') !>((g (state-json:x-json env s(refresh ~h1) own ~) 'refresh')))
    (expect-eq !>(`(unit json)``b+|) !>((g (state-json:x-json e(reg |) sta own ~) 'registered')))
    ::  the bunt of the state is strict (which is why +on-init must pin it)
    (expect-eq !>(`(unit json)``b+&) !>((g (state-json:x-json env *state-0 own ~) 'strict')))
    ::  the output is valid JSON text that parses back to itself
    =/  j  (state-json:x-json env sta own `'0v1')
    (expect-eq !>(`(unit json)``j) !>((de:json:html (en:json:html j))))
  ==
++  test-de-add
  =/  d  |=(t=@t (de-add:x-json (jon t)))
  ;:  weld
    (expect-eq !>(`(unit [@ud ?])``[2.000.000.000.000.000.111 |]) !>((d '{"tip":"2000000000000000111","accept":false}')))
    (expect-eq !>(`(unit [@ud ?])``[20 &]) !>((d '{"tip":"20","accept":true}')))
    (expect-eq !>(`(unit [@ud ?])``[20 |]) !>((d '{"tip":"20"}')))
    (expect-eq !>(`(unit [@ud ?])``[20 |]) !>((d '{"tip":"20","other":1}')))
    (expect-eq !>(`(unit [@ud ?])`~) !>((d '{"tip":20}')))
    (expect-eq !>(`(unit [@ud ?])`~) !>((d '{"tip":"020"}')))
    (expect-eq !>(`(unit [@ud ?])`~) !>((d '{"tip":"0"}')))
    (expect-eq !>(`(unit [@ud ?])`~) !>((d '{"tip":"9223372036854775808"}')))
    (expect-eq !>(`(unit [@ud ?])`~) !>((d '{"tip":"https://x.com/a/status/20"}')))
    (expect-eq !>(`(unit [@ud ?])`~) !>((d '{"tip":"20","accept":"true"}')))
    (expect-eq !>(`(unit [@ud ?])`~) !>((d '{"tip":"20","accept":1}')))
    (expect-eq !>(`(unit [@ud ?])`~) !>((d '{"accept":true}')))
    (expect-eq !>(`(unit [@ud ?])`~) !>((d '["20"]')))
    (expect-eq !>(`(unit [@ud ?])`~) !>((d 'null')))
  ==
++  test-de-ship
  =/  d  |=(t=@t (de-ship:x-json (jon t)))
  ;:  weld
    (expect-eq !>(`(unit @p)``who) !>((d (rap 3 ~['{"ship":"' whos '"}']))))
    (expect-eq !>(`(unit @p)``~zod) !>((d '{"ship":"~zod"}')))
    (expect-eq !>(`(unit @p)`~) !>((d '{"ship":"zod"}')))
    (expect-eq !>(`(unit @p)`~) !>((d '{"ship":"~zodd"}')))
    (expect-eq !>(`(unit @p)`~) !>((d '{"ship":""}')))
    (expect-eq !>(`(unit @p)`~) !>((d '{"ship":5}')))
    (expect-eq !>(`(unit @p)`~) !>((d '{"who":"~zod"}')))
    (expect-eq !>(`(unit @p)`~) !>((d '"~zod"')))
    (expect-eq !>(`(unit @p)`~) !>((d (rap 3 ~['{"ship":"' (fil 3 65 'a') '"}']))))
  ==
++  test-de-config
  =/  d  |=(t=@t (de-config:x-json (jon t)))
  =/  u  |=(a=(unit [(unit @ud) (unit ?)]) a)
  ;:  weld
    (expect-eq !>((u `[`86.400 ~])) !>((d '{"refresh":86400}')))
    (expect-eq !>((u `[~ `&])) !>((d '{"strict":true}')))
    (expect-eq !>((u `[~ `|])) !>((d '{"strict":false}')))
    (expect-eq !>((u `[`3.600 `&])) !>((d '{"refresh":3600,"strict":true}')))
    (expect-eq !>((u `[`0 ~])) !>((d '{"refresh":0}')))
    (expect-eq !>((u ~)) !>((d '{}')))
    (expect-eq !>((u ~)) !>((d '{"other":1}')))
    (expect-eq !>((u ~)) !>((d '{"refresh":"86400"}')))
    (expect-eq !>((u ~)) !>((d '{"refresh":1.5}')))
    (expect-eq !>((u ~)) !>((d '{"refresh":-1}')))
    (expect-eq !>((u ~)) !>((d '{"refresh":1e3}')))
    (expect-eq !>((u ~)) !>((d '{"refresh":12345678901}')))
    (expect-eq !>((u ~)) !>((d '{"strict":"true"}')))
    (expect-eq !>((u ~)) !>((d '{"strict":1}')))
    ::  one good key does not excuse a bad one
    (expect-eq !>((u ~)) !>((d '{"refresh":3600,"strict":"yes"}')))
    (expect-eq !>((u ~)) !>((d '{"refresh":true,"strict":true}')))
    (expect-eq !>((u ~)) !>((d '[]')))
  ==
--
