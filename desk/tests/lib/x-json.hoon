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
++  born  'Mon Nov 30 10:05:23 +0000 2026'
++  jon   |=(t=@t (need (de:json:html t)))
++  prf
  ^-  proof
  :*  who  0xabc  nym
      [0 1 (my [1 [2 0xabc]] ~) `who `[%if .203.0.113.7 31.337]]
      42  'alice'  'Alice'
      2.000.000.000.000.000.000  2.000.000.000.000.000.111
      ~[2.000.000.000.000.000.111]
      3  1.796.036.723.000
      born
  ==
++  ide
  ^-  ident
  :*  prf  %verified  %packet
      attested=&
      first=t0  checked=(add t0 ~h1)  tried=(add t0 ~h2)  due=(add t0 ~d1)
      strikes=0  sick=~  rival=~  why=~
  ==
++  env
  ^-  env:x-json
  [(add t0 ~s5) ~zod 0v0 & |=(@p ~) |=(@p ~) |=(@p ~) |=(@p ~)]
++  sta
  ^-  state-1
  :*  %1  next=7
      jobs=(my [3 `job`[[%ship who 0xabc] %refresh ~ `[5 1 t0] ~ t0]] ~)
      queue=~[[[%tip 99] %manual]]
      ids=(my [who ide] [~zod ide] ~)
      cold=(my [~marzod `chill`[(add t0 ~m2) 2 %conflict 2.000.000.000.000.000.111]] ~)
      adds=~[[5 t0 ~] [6 t0 `&+who] [7 t0 `|+%edited]]
      block=(silt ~[~nec ~bud])
      bucket=[57 t0]  bad=2  halt=~  tick=~  mine=~
      csrf=0v1a.2b3c4  refresh=~d1  base=''
  ==
++  keys
  |=  j=json
  ^-  (list @t)
  ?.  ?=([%o *] j)  ~
  (sort ~(tap in ~(key by p.j)) aor)
++  get  |=([j=json k=@t] ?.(?=([%o *] j) ~ (~(get by p.j) k)))
::  the keys of "own", whatever its state (json-delta, CONTRACT 4.6)
::
++  own-keys
  ^-  (list @t)
  %+  sort
    :~  'ship'  'nym'  'x'  'state'  'why'  'handle'  'name'  'author'  'root'  'tip'
        'events'  'life'  'rift'  'jael_life'  'jael_rift'  'match'  'fief'  'checked'
        'created'  'replies'
    ==
  aor
::
++  test-ident-json
  %+  expect-eq
    !>  %-  jon
    %-  crip
    ;:  weld
      "\{\"ship\":\"{(trip whos)}\",\"nym\":\".resides.inscribed\","
      "\"handle\":\"alice\",\"name\":\"Alice\",\"author\":\"42\","
      "\"root\":\"2000000000000000000\",\"tip\":\"2000000000000000111\",\"chain\":[\"2000000000000000111\"],"
      "\"events\":1,\"life\":1,\"rift\":0,\"fief\":\"203.0.113.7:31337\","
      "\"created\":\"Mon Nov 30 10:05:23 +0000 2026\",\"replies\":3,"
      "\"status\":\"verified\",\"attested\":true,\"source\":\"packet\",\"checking\":true,"
      "\"first\":1796126400,\"checked\":1796130000,\"tried\":1796133600,\"due\":1796212800,"
      "\"strikes\":0,\"rival\":null,\"why\":null}"
    ==
  !>((ident-json:x-json who ide &))
++  test-ident-json-has-no-removed-key
  ::  the settled-tip flags and the nested "x" object are gone
  =/  j  (ident-json:x-json who ide |)
  ;:  weld
    (expect-eq !>(`(unit json)`~) !>((get j 'loose')))
    (expect-eq !>(`(unit json)`~) !>((get j 'accepted')))
    (expect-eq !>(`(unit json)`~) !>((get j 'x')))
    (expect-eq !>(25) !>((lent (keys j))))
    ::  control: a key that is there
    (expect-eq !>(`(unit json)``s+'42') !>((get j 'author')))
  ==
++  test-ident-json-variants
  =/  i  ide
  =/  g  get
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
    %+  expect-eq  !>(`(unit json)``s+'9223372036854775807')
    !>((g (ident-json:x-json who i(author.proof (dec (bex 63))) |) 'author'))
    %+  expect-eq  !>(`(unit json)``n+'0')
    !>((g (ident-json:x-json who i(first `@da`0) |) 'first'))
    ::  a display string X did not give is null, not ""
    %+  expect-eq  !>(`(unit json)`[~ ~])
    !>((g (ident-json:x-json who i(handle.proof '') |) 'handle'))
    %+  expect-eq  !>(`(unit json)`[~ ~])
    !>((g (ident-json:x-json who i(name.proof '') |) 'name'))
    %+  expect-eq  !>(`(unit json)`[~ ~])
    !>((g (ident-json:x-json who i(created.proof '') |) 'created'))
    ::  "events" counts the pinned chain
    %+  expect-eq  !>(`(unit json)``n+'3')
    !>((g (ident-json:x-json who i(chain.proof ~[5 6 7]) |) 'events'))
    %+  expect-eq  !>(`(unit json)``(jon '["5","6","7"]'))
    !>((g (ident-json:x-json who i(chain.proof ~[5 6 7]) |) 'chain'))
  ==
++  test-hostile-strings-stay-strings
  ::  X's strings go out as JSON strings, whatever is in them, and the text
  ::  parses back to the same value
  =/  bad=@t  '<img src=x onerror=alert(1)>"\\\0a</script>\e2\80\ae'
  =/  i  ide
  =/  j  (ident-json:x-json who i(handle.proof bad, name.proof bad, created.proof bad) |)
  =/  o  (own-json:x-json who `nym `[1 2] `i(handle.proof bad, name.proof bad, created.proof bad) ~ `1 `0)
  ;:  weld
    (expect-eq !>(`(unit json)``s+bad) !>((get j 'handle')))
    (expect-eq !>(`(unit json)``s+bad) !>((get j 'name')))
    (expect-eq !>(`(unit json)``s+bad) !>((get j 'created')))
    (expect-eq !>(`(unit json)``j) !>((de:json:html (en:json:html j))))
    (expect-eq !>(`(unit json)``s+bad) !>((get o 'handle')))
    (expect-eq !>(`(unit json)``o) !>((de:json:html (en:json:html o))))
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
    !>((jon '{"ship":"~marzod","why":"conflict","tries":2,"until":1796126520,"tip":"2000000000000000111"}'))
  !>((cold-json:x-json ~marzod [(add t0 ~m2) 2 %conflict 2.000.000.000.000.000.111]))
++  test-own-json
  =/  i  ide                                  ::  an arm cannot be edited in place
  =/  pas=(unit [@ud @ud])  `[2.000.000.000.000.000.000 2.000.000.000.000.000.111]
  =/  full
    |=  [state=tape why=tape jl=tape jr=tape match=tape]
    %-  jon
    %-  crip
    ;:  weld
      "\{\"ship\":\"{(trip whos)}\",\"nym\":\".resides.inscribed\",\"x\":true,"
      "\"state\":{state},\"why\":{why},"
      "\"handle\":\"alice\",\"name\":\"Alice\",\"author\":\"42\","
      "\"root\":\"2000000000000000000\",\"tip\":\"2000000000000000111\","
      "\"events\":1,\"life\":1,\"rift\":0,\"jael_life\":{jl},\"jael_rift\":{jr},\"match\":{match},"
      "\"fief\":\"203.0.113.7:31337\",\"checked\":1796130000,"
      "\"created\":\"Mon Nov 30 10:05:23 +0000 2026\",\"replies\":3}"
    ==
  =/  bare
    |=  [state=tape why=tape]
    %-  jon
    %-  crip
    ;:  weld
      "\{\"ship\":\"{(trip whos)}\",\"nym\":\".resides.inscribed\",\"x\":true,"
      "\"state\":{state},\"why\":{why},"
      "\"handle\":null,\"name\":null,\"author\":null,"
      "\"root\":\"2000000000000000000\",\"tip\":\"2000000000000000111\","
      "\"events\":null,\"life\":null,\"rift\":null,\"jael_life\":1,\"jael_rift\":0,\"match\":null,"
      "\"fief\":null,\"checked\":null,\"created\":null,\"replies\":null}"
    ==
  ;:  weld
    ::  not an %x comet: the ship and its mnemonym, nothing else
    %+  expect-eq
      !>  %-  jon
      %-  crip
      ;:  weld
        "\{\"ship\":\"~zod\",\"nym\":\".zod\",\"x\":false,\"state\":\"none\",\"why\":null,"
        "\"handle\":null,\"name\":null,\"author\":null,\"root\":null,\"tip\":null,"
        "\"events\":null,\"life\":null,\"rift\":null,\"jael_life\":null,\"jael_rift\":null,\"match\":null,"
        "\"fief\":null,\"checked\":null,\"created\":null,\"replies\":null}"
      ==
    !>((own-json:x-json ~zod `'.zod' ~ `ide `%gone `1 `0))
    ::  no check has ended yet: the ids our pass names are already shown
    (expect-eq !>((bare "\"pending\"" "null")) !>((own-json:x-json who `nym pas ~ ~ `1 `0)))
    (expect-eq !>((full "\"verified\"" "null" "1" "0" "true")) !>((own-json:x-json who `nym pas `ide ~ `1 `0)))
    ::  jael disagrees about the life: match is false
    (expect-eq !>((full "\"verified\"" "null" "2" "0" "false")) !>((own-json:x-json who `nym pas `ide ~ `2 `0)))
    ::  jael does not know: match is false
    (expect-eq !>((full "\"verified\"" "null" "null" "null" "false")) !>((own-json:x-json who `nym pas `ide ~ ~ ~)))
    ::  failures: .mine first, then the record's why, then a status that is not %verified.
    ::  "checked" stays the last SUCCESSFUL check
    (expect-eq !>((bare "\"failed\"" "\"gone\"")) !>((own-json:x-json who `nym pas ~ `%gone `1 `0)))
    (expect-eq !>((full "\"failed\"" "\"gone\"" "1" "0" "true")) !>((own-json:x-json who `nym pas `i(tried (add t0 ~d3)) `%gone `1 `0)))
    (expect-eq !>((full "\"failed\"" "\"edited\"" "1" "0" "true")) !>((own-json:x-json who `nym pas `i(why `%edited) ~ `1 `0)))
    (expect-eq !>((full "\"failed\"" "\"stale\"" "1" "0" "true")) !>((own-json:x-json who `nym pas `i(status %stale) ~ `1 `0)))
  ==
++  test-own-json-keys-and-nulls
  ::  every key is always present, in every state
  =/  i  ide
  =/  pas=(unit [@ud @ud])  `[7 9]
  =/  a  (own-json:x-json ~zod ~ ~ ~ ~ ~ ~)
  =/  b  (own-json:x-json who `nym pas ~ ~ ~ ~)
  =/  c  (own-json:x-json who `nym pas `ide ~ `1 `0)
  =/  d  (own-json:x-json who ~ pas `i(handle.proof '', name.proof '', created.proof '', fief.point.proof ~) ~ `1 `0)
  ;:  weld
    (expect-eq !>(own-keys) !>((keys a)))
    (expect-eq !>(own-keys) !>((keys b)))
    (expect-eq !>(own-keys) !>((keys c)))
    (expect-eq !>(own-keys) !>((keys d)))
    (expect-eq !>(20) !>((lent own-keys)))
    (expect-eq !>(`(unit json)`[~ ~]) !>((get a 'nym')))
    ::  with no record the ids come from our pass; with one, from the record
    (expect-eq !>([`(unit json)``s+'7' `(unit json)``s+'9']) !>([(get b 'root') (get b 'tip')]))
    (expect-eq !>(`(unit json)``s+'2000000000000000111') !>((get c 'tip')))
    (expect-eq !>(`(unit json)``n+'1') !>((get c 'events')))
    ::  the author id is a string
    (expect-eq !>(`(unit json)``s+'42') !>((get c 'author')))
    ::  strings X did not give, no fief, no mnemonym: null
    (expect-eq !>(`(list (unit json))`(reap 5 `(unit json)`[~ ~])) !>((turn `(list @t)`~['nym' 'handle' 'name' 'created' 'fief'] |=(k=@t (get d k)))))
    ::  removed keys
    (expect-eq !>(`(unit json)`~) !>((get c 'loose')))
    (expect-eq !>(`(unit json)`~) !>((get c 'strict')))
  ==
++  test-state-json
  =/  own=json  (own-json:x-json ~zod ~ ~ ~ ~ ~ ~)
  =/  j  (state-json:x-json env sta own `'0v1a.2b3c4')
  =/  g  |=(k=@t (get j k))
  ;:  weld
    (expect-eq !>(`(unit json)``s+'~zod') !>((g 'our')))
    (expect-eq !>(`(unit json)``n+'1796126405') !>((g 'now')))
    (expect-eq !>(`(unit json)``b+&) !>((g 'registered')))
    (expect-eq !>(`(unit json)``b+|) !>((g 'test')))
    (expect-eq !>(`(unit json)``s+'') !>((g 'base')))
    (expect-eq !>(`(unit json)`[~ ~]) !>((g 'halt')))
    (expect-eq !>(`(unit json)``n+'86400') !>((g 'refresh')))
    (expect-eq !>(`(unit json)``(jon '{"jobs":1,"queued":1}')) !>((g 'busy')))
    ::  57 tokens at t0, five whole seconds later: 62, capped at 60
    (expect-eq !>(`(unit json)``(jon '{"tokens":60,"cap":60}')) !>((g 'bucket')))
    (expect-eq !>(`(unit json)``n+'2') !>((g 'bad')))
    (expect-eq !>(`(unit json)``s+'0v1a.2b3c4') !>((g 'csrf')))
    (expect-eq !>(`(unit json)``own) !>((g 'own')))
    ::  our own ship (~zod here) is not in "ids"; the other record is being checked
    (expect-eq !>(`(unit json)``a+~[(ident-json:x-json who ide &)]) !>((g 'ids')))
    %+  expect-eq
      !>(`(unit json)``(jon '[{"ship":"~marzod","why":"conflict","tries":2,"until":1796126520,"tip":"2000000000000000111"}]'))
    !>((g 'cold'))
    %+  expect-eq
      !>(`(unit json)``a+~[(add-json:x-json [5 t0 ~]) (add-json:x-json [6 t0 `&+who]) (add-json:x-json [7 t0 `|+%edited])])
    !>((g 'adds'))
    (expect-eq !>(`(unit json)``(jon '["~nec","~bud"]')) !>((g 'block')))
    ::  the setting that is gone
    (expect-eq !>(`(unit json)`~) !>((g 'strict')))
    %+  expect-eq
      !>  ^-  (list @t)
      %+  sort
        :~  'csrf'  'our'  'now'  'registered'  'test'  'base'  'halt'  'refresh'  'bucket'  'bad'
            'busy'  'own'  'ids'  'cold'  'adds'  'block'
        ==
      aor
    !>((keys j))
  ==
++  test-state-json-flags
  =/  own=json  ~
  =/  g  get
  =/  e  env
  =/  s  sta
  ;:  weld
    ::  the scry form has no csrf key at all
    (expect-eq !>(`(unit json)`~) !>((g (state-json:x-json env sta own ~) 'csrf')))
    (expect-eq !>(`(unit json)``b+&) !>((g (state-json:x-json env s(base 'http://127.0.0.1:8787') own ~) 'test')))
    (expect-eq !>(`(unit json)``s+'http://127.0.0.1:8787') !>((g (state-json:x-json env s(base 'http://127.0.0.1:8787') own ~) 'base')))
    (expect-eq !>(`(unit json)``n+'1796130000') !>((g (state-json:x-json env s(halt `(add t0 ~h1)) own ~) 'halt')))
    (expect-eq !>(`(unit json)``n+'3600') !>((g (state-json:x-json env s(refresh ~h1) own ~) 'refresh')))
    (expect-eq !>(`(unit json)``b+|) !>((g (state-json:x-json e(reg |) sta own ~) 'registered')))
    ::  the tokens refill one per whole second and never pass the cap
    (expect-eq !>(`(unit json)``(jon '{"tokens":10,"cap":60}')) !>((g (state-json:x-json env s(bucket [5 t0]) own ~) 'bucket')))
    (expect-eq !>(`(unit json)``(jon '{"tokens":5,"cap":60}')) !>((g (state-json:x-json env s(bucket [5 (add t0 ~s5)]) own ~) 'bucket')))
    (expect-eq !>(`(unit json)``(jon '{"tokens":5,"cap":60}')) !>((g (state-json:x-json env s(bucket [5 (add t0 ~h1)]) own ~) 'bucket')))
    ::  the output is valid JSON text that parses back to itself
    =/  j  (state-json:x-json env sta own `'0v1')
    (expect-eq !>(`(unit json)``j) !>((de:json:html (en:json:html j))))
  ==
++  test-de-add
  =/  d  |=(t=@t (de-add:x-json (jon t)))
  ;:  weld
    (expect-eq !>(`(unit @ud)``2.000.000.000.000.000.111) !>((d '{"tip":"2000000000000000111"}')))
    (expect-eq !>(`(unit @ud)``20) !>((d '{"tip":"20"}')))
    ::  any other key is ignored, the old "accept" among them: nothing reads it
    (expect-eq !>(`(unit @ud)``20) !>((d '{"tip":"20","other":1}')))
    (expect-eq !>(`(unit @ud)``20) !>((d '{"tip":"20","accept":true}')))
    (expect-eq !>(`(unit @ud)``20) !>((d '{"tip":"20","accept":"junk"}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"tip":20}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"tip":"020"}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"tip":"0"}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"tip":"9223372036854775808"}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"tip":"https://x.com/a/status/20"}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"accept":true}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '["20"]')))
    (expect-eq !>(`(unit @ud)`~) !>((d 'null')))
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
  ;:  weld
    (expect-eq !>(`(unit @ud)``86.400) !>((d '{"refresh":86400}')))
    (expect-eq !>(`(unit @ud)``0) !>((d '{"refresh":0}')))
    ::  the refresh interval is the only setting.  "strict" is gone: alone it
    ::  is not a config body, beside "refresh" it is ignored like any other key
    (expect-eq !>(`(unit @ud)`~) !>((d '{"strict":true}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"strict":false}')))
    (expect-eq !>(`(unit @ud)``3.600) !>((d '{"refresh":3600,"strict":true}')))
    (expect-eq !>(`(unit @ud)``3.600) !>((d '{"refresh":3600,"other":"x"}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"other":1}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"refresh":"86400"}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"refresh":1.5}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"refresh":-1}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"refresh":1e3}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"refresh":12345678901}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '{"refresh":true}')))
    (expect-eq !>(`(unit @ud)`~) !>((d '[]')))
  ==
--
