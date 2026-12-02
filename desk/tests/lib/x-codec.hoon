::  tests/lib/x-codec.hoon: dat, pass, name, base62, <data>, ids
::
::    GENERATED from vectors/vectors.json -- do not edit by hand.
::    every vector value is embedded below; nothing is read at test time.
::    each +test-* arm yields the NAMES of the vectors that failed; the
::    +test-teeth-* arms corrupt a vector and require the check to fail.
::
/-  *x
/+  *test, *x-codec
|%
++  fails
  |=  res=(list [nam=@t ok=?])
  ^-  (list @t)
  (murn res |=([nam=@t ok=?] ?:(ok ~ `nam)))
++  none
  |=  res=(list [nam=@t ok=?])
  ^-  tang
  ?~  res  ['no vectors' ~]
  (expect-eq !>(`(list @t)`~) !>((fails res)))
++  all-false
  |=  res=(list [nam=@t ok=?])
  ^-  tang
  ?~  res  ['no vectors' ~]
  (expect-eq !>(`(list @t)`~) !>((murn res |=([nam=@t ok=?] ?:(ok `nam ~)))))
::  --- constants (vectors.json `constants`)
++  test-constants
  %-  none
  :~  ['dom' =(%x dom)]
      ['kelvin' =(1 kelvin)]
      ['max-id' =(9.223.372.036.854.775.807 max-id)]
      ['max-events' =(32 max-events)]
      ['max-pass-bits' =(704 max-pass-bits)]
      ['max-dat-bits' =(104 max-dat-bits)]
      ['mat-dom' =([13 0x1e38] (mat dom))]
      ['alphabet' =('0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz' (rap 3 (turn (gulf 0 61) b62-chr)))]
      ['alphabet-back' =((gulf 0 61) (murn (rip 3 '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz') b62-val))]
      ['not-digits' =(~ (murn (rip 3 ' /:@[`{-_+=.~') b62-val))]
  ==
::  --- dat
++  vec-dat
  ^-  (list [id=@ud dat=@ bits=@ud])
  :~  [20 0x518.de38 27]
      [1.234.567.890.123.456.789 0x112.210f.47de.9811.5ec0.de38 89]
      [2.127.343.225.924.902.936 0x1d8.5d76.4909.6601.8ec0.de38 89]
      [2.000.000.000.000.000.000 0x1bc.16d6.74ec.8000.0ec0.de38 89]
      [9.223.372.036.854.775.807 0x7ff.ffff.ffff.ffff.ffc0.de38 91]
  ==
++  chk-dat
  |=  [id=@ud dat=@ bits=@ud]
  ^-  ?
  ?&  =(dat (make-dat 1 id))
      =(`[1 id] (parse-dat dat))
      =(bits (met 0 dat))
  ==
++  test-dat
  (none (turn vec-dat |=(v=[id=@ud dat=@ bits=@ud] [(scot %ud id.v) (chk-dat v)])))
++  test-teeth-dat
  %-  all-false
  %-  zing
  %+  turn  vec-dat
  |=  v=[id=@ud dat=@ bits=@ud]
  :~  [(cat 3 'id+1 ' (scot %ud id.v)) (chk-dat v(id +(id.v)))]
      [(cat 3 'dat^1 ' (scot %ud id.v)) (chk-dat v(dat (mix 1 dat.v)))]
      [(cat 3 'bits ' (scot %ud id.v)) (chk-dat v(bits +(bits.v)))]
  ==
++  vec-dat-reject
  ^-  (list [nam=@t dat=@])
  :~  ['zero' 0x0]
      ['id-zero' 0x1.de38]
      ['id-2^63' 0x2000.0000.0000.0000.0080.de38]
      ['id-2^64-1' 0x3fff.ffff.ffff.ffff.c080.de38]
      ['wrong-domain-y' 0x1bc.16d6.74ec.8000.0ec0.de78]
      ['trailing-bit' 0x3bc.16d6.74ec.8000.0ec0.de38]
      ['two-items' 0xde38]
      ['bex-40' 0x100.0000.0000]
      ['bex-4000' 0x1.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000]
      ['mat-x-only' 0x1e38]
  ==
++  test-dat-reject
  (none (turn vec-dat-reject |=(v=[nam=@t dat=@] [nam.v =(~ (parse-dat dat.v))])))
++  test-teeth-dat-reject
  ::  the same check on every GOOD dat must say "not rejected"
  (all-false (turn vec-dat |=(v=[id=@ud dat=@ bits=@ud] [(scot %ud id.v) =(~ (parse-dat dat.v))])))
++  test-dat-foreign-kelvin
  ::  kelvin is returned, not judged
  ;:  weld
    (expect-eq !>(`(unit [@ud @ud])``[2 2.000.000.000.000.000.000]) !>((parse-dat 0xde0.b6b3.a764.0000.7604.9e38)))
    (expect-eq !>(`@`0xde0.b6b3.a764.0000.7604.9e38) !>((make-dat 2 2.000.000.000.000.000.000)))
  ==
::  --- +mat-at against the kernel's +mat (properties, not vectors)
++  test-mat-at
  =/  vals=(list @)
    :~  0  1  2  3  7  8  255  256  %x  (bex 62)  (dec (bex 63))  (bex 63)
        (dec (bex 64))  (dec (bex 104))  (dec (bex 255))
    ==
  %-  none
  %+  weld
    %+  turn  vals
    |=  v=@
    =/  m  (mat v)
    :-  (cat 3 'round-trip ' (scot %ux v))
    ?&  =(`[p.m v] (mat-at q.m p.m 0 255))
        ::  same item at an offset, behind 5 one-bits
        =(`[p.m v] (mat-at (can 0 ~[[5 31] m]) (add 5 p.m) 5 255))
        ::  agrees with +rub wherever +rub is safe
        =([p.m v] (rub 0 q.m))
    ==
  :~  ['cap' =(~ (mat-at q:(mat (bex 63)) p:(mat (bex 63)) 0 63))]
      ['cap-ok' =(`[p:(mat (dec (bex 63))) (dec (bex 63))] (mat-at q:(mat (dec (bex 63))) p:(mat (dec (bex 63))) 0 63))]
      ['empty' =(~ (mat-at 0 0 0 8))]
      ['past-end' =(~ (mat-at 1 1 1 8))]
      ['zero-run-9' =(~ (mat-at (bex 9) 10 0 255))]
      ['zero-run-33' =(~ (mat-at (bex 33) 34 0 255))]
      ['truncated' =(~ (mat-at q:(mat 255) (dec p:(mat 255)) 0 255))]
      ['lone-1-bit' =(`[1 0] (mat-at 1 1 0 8))]
      ::  the length-of-length bound holds whatever the cap: 8 zero bits pass, 9 do not
      ['bound-8' =(`[p:(mat (bex 254)) (bex 254)] (mat-at q:(mat (bex 254)) p:(mat (bex 254)) 0 1.000))]
      ['bound-9' =(~ (mat-at q:(mat (bex 255)) p:(mat (bex 255)) 0 1.000))]
  ==
::  --- canonical form: an item whose value is padded with a zero bit is one
::      +rub and +mat-at both read, so only the re-encode checks refuse it
++  pad-mat
  |=  a=@
  ^-  [p=@ud q=@]
  =/  m  (mat (add a (bex (met 0 a))))
  [p.m (sub q.m (bex (dec p.m)))]
++  test-noncanonical
  =/  id=@ud   2.000.000.000.000.000.000
  =/  dat=@    (make-dat 1 id)
  =/  ugn=@    0x7b0e.22f9.24bf.d30e.a08c.f36a.4e26.74d4.53fe.be19.6ae3.604b.a2d8.1a5d.9f33.9931
  =/  pad-kel  (can 0 ~[(mat %x) (pad-mat 1) (mat id)])
  =/  pad-dom  (can 0 ~[(pad-mat %x) (mat 1) (mat id)])
  =/  pad-id   (can 0 ~[(mat %x) (mat 1) (pad-mat id) [1 1]])
  =/  pad-pas  (can 0 ~[[8 'c'] [256 ugn] [256 7] (pad-mat dat) [3 5]])
  =/  pd       (pad-mat dat)
  %-  none
  :~  ['pad-mat-differs' !=((mat 1) (pad-mat 1))]
      ['rub-reads-it' =([p.pd dat] (rub 0 (can 0 ~[pd [1 1]])))]
      ['mat-at-reads-it' =(`[p.pd dat] (mat-at (can 0 ~[pd [1 1]]) +(p.pd) 0 104))]
      ['good-dat' =(`[1 id] (parse-dat dat))]
      ['padded-kelvin' =(~ (parse-dat pad-kel))]
      ['padded-domain' =(~ (parse-dat pad-dom))]
      ['padded-id' =(~ (parse-dat pad-id))]
      ['good-pass' =(`[ugn 7 dat 5] (split-pass (make-pass ugn 7 dat 5)))]
      ['padded-dat-in-pass' =(~ (split-pass pad-pas))]
      ['padded-pass-differs' !=(pad-pas (make-pass ugn 7 dat 5))]
  ==
::  --- base62
++  vec-b62
  ^-  (list [val=@ len=@ud txt=@t])
  :~  [0x0 88 '0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000']
      [0x1 88 '0000000000000000000000000000000000000000000000000000000000000000000000000000000000000001']
      [0x3d 88 '000000000000000000000000000000000000000000000000000000000000000000000000000000000000000z']
      [0x3e 88 '0000000000000000000000000000000000000000000000000000000000000000000000000000000000000010']
      [0xff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff 88 '3xQ7u0TdSQOAlXucRgtEoQP8QexgEB65VVXUQoroORMPiZgdvDIDSZd5Sw8zpe3jhUi2lg7KLIzvLNfnfJsygEaV']
      [0x0 96 '000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000']
      [0x1 96 '000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000001']
      [0xff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff 96 '56NztDntjw4LcBSPjii2kw3fCS5j1kN4PGraulltHhAosZxGPq5zNI9kX6JLB9gNiXwwVDnaLinkTuccM4jEnEH2byVHgFI7']
      [0x41.403f.3e3d.3c3b.3a39.3837.3635.3433.3231.302f.2e2d.2c2b.2a29.2827.2625.2423.2221.201f.1e1d.1c1b.1a19.1817.1615.1413.1211.100f.0e0d.0c0b.0a09.0807.0605.0403.0201 88 '10YNyZDMlrtQwD2KlOuqzIC20LoShmGBlVyI79p4qoHfIJfv7Zx3nMWBSX8iKMxRo3M3sy47YS0d85ESrj3AVFFR']
      [0x47.4645.4443.4241.403f.3e3d.3c3b.3a39.3837.3635.3433.3231.302f.2e2d.2c2b.2a29.2827.2625.2423.2221.201f.1e1d.1c1b.1a19.1817.1615.1413.1211.100f.0e0d.0c0b.0a09.0807.0605.0403.0201 96 '1Q5PGz5U7f8oOUYssXglDhzUmwXscZj6VsYgVDrSLPa4VCol2kd0UBoJtr9wVC7kanO3HehgHNyTwP3R1zGtghghHJQ5XWDJ']
  ==
++  chk-b62
  |=  [val=@ len=@ud txt=@t]
  ^-  ?
  &(=(`txt (b62-encode val len)) =(`val (b62-decode txt)) =(len (met 3 txt)))
++  test-b62
  (none (turn vec-b62 |=(v=[val=@ len=@ud txt=@t] [(scot %ux val.v) (chk-b62 v)])))
++  test-teeth-b62
  %-  all-false
  %-  zing
  %+  turn  vec-b62
  |=  v=[val=@ len=@ud txt=@t]
  :~  [(cat 3 'val+1 ' (scot %ux val.v)) (chk-b62 v(val +(val.v)))]
      [(cat 3 'len-1 ' (scot %ux val.v)) (chk-b62 v(len (dec len.v)))]
      [(cat 3 'txt ' (scot %ux val.v)) (chk-b62 v(txt (cat 3 txt.v '0')))]
  ==
++  test-b62-edges
  %-  none
  :~  ['does-not-fit' =(~ (b62-encode 62 1))]
      ['fits' =(`'z' (b62-encode 61 1))]
      ['len-0' =(~ (b62-encode 1 0))]
      ['decode-empty' =(~ (b62-decode ''))]
      ['decode-97' =(~ (b62-decode (fil 3 97 '0')))]
      ['decode-96' =(`0 (b62-decode (fil 3 96 '0')))]
      ['decode-bad-char' =(~ (b62-decode 'ab-c'))]
      ['2^520-fits-88' =(`(dec (bex 520)) (bind (b62-encode (dec (bex 520)) 88) |=(t=@t (need (b62-decode t)))))]
      ['2^568-fits-96' =(`(dec (bex 568)) (bind (b62-encode (dec (bex 568)) 96) |=(t=@t (need (b62-decode t)))))]
  ==
::  --- <data>
++  vec-data
  ^-  (list [nam=@t d=data txt=@t])
  :~  ['no-fief' [0x7b0e.22f9.24bf.d30e.a08c.f36a.4e26.74d4.53fe.be19.6ae3.604b.a2d8.1a5d.9f33.9931 0xb571.3a86.8851.bf2a.c702.a089.254c.a801.14dc.dfd6.5b3d.3531.396e.a5fd.1230.ab6a ~] '2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG']
      ['fief' [0x7b0e.22f9.24bf.d30e.a08c.f36a.4e26.74d4.53fe.be19.6ae3.604b.a2d8.1a5d.9f33.9931 0xb571.3a86.8851.bf2a.c702.a089.254c.a801.14dc.dfd6.5b3d.3531.396e.a5fd.1230.ab6a [~ .203.0.113.7 31.337]] '2RHuiDo9rr1vo2kylhbxmqyKatQeHD3s8SaV2nRAlLKDtShaDHdpxSVgx2Hlnf5JEDv3xNWNFHjUGIf3oh8tBrlh4MM4PEAb']
      ['fief-low-port' [0x7b0e.22f9.24bf.d30e.a08c.f36a.4e26.74d4.53fe.be19.6ae3.604b.a2d8.1a5d.9f33.9931 0xb571.3a86.8851.bf2a.c702.a089.254c.a801.14dc.dfd6.5b3d.3531.396e.a5fd.1230.ab6a [~ .1.2.3.4 1]] '000Id6JifaBO6PlNbTNVR66km3hyilckycxGaV7bFuNeP4xSor2O0MtkOMSgHwYzA5eQrajbl45vtSEmTEq3vffW4dlF7Xn7']
      ['small-values' [0x1 0x1 ~] '000000000000000000000000000000000000000000042ebS5q5hiPQaogoRbMMUhKkS7mY5F842DTGCCUy3HemO']
  ==
++  chk-data
  |=  [nam=@t d=data txt=@t]
  ^-  ?
  ?&  =(txt (en-data d))
      =(`d (de-data txt))
      =(?~(fief.d 88 96) (met 3 txt))
  ==
++  test-data
  (none (turn vec-data |=(v=[nam=@t d=data txt=@t] [nam.v (chk-data v)])))
++  test-teeth-data
  %-  all-false
  %-  zing
  %+  turn  vec-data
  |=  v=[nam=@t d=data txt=@t]
  :~  [(cat 3 'ugn ' nam.v) (chk-data v(ugn.d (mix 1 ugn.d.v)))]
      [(cat 3 'cry ' nam.v) (chk-data v(cry.d (mix 1 cry.d.v)))]
      [(cat 3 'fief ' nam.v) (chk-data v(fief.d ?~(fief.d.v `[.1.2.3.4 1] ~)))]
  ==
++  vec-data-reject
  ^-  (list [nam=@t txt=@t])
  :~  ['len-87' 'nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG']
      ['len-89' '02nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG']
      ['len-95' 'RHuiDo9rr1vo2kylhbxmqyKatQeHD3s8SaV2nRAlLKDtShaDHdpxSVgx2Hlnf5JEDv3xNWNFHjUGIf3oh8tBrlh4MM4PEAb']
      ['len-97' '02RHuiDo9rr1vo2kylhbxmqyKatQeHD3s8SaV2nRAlLKDtShaDHdpxSVgx2Hlnf5JEDv3xNWNFHjUGIf3oh8tBrlh4MM4PEAb']
      ['empty' '']
      ['bad-char-dash' '2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7A-']
      ['bad-char-space' '2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp7 Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG']
      ['88-with-flag-1' '2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AH']
      ['96-with-flag-0' '2RHuiDo9rr1vo2kylhbxmqyKatQeHD3s8SaV2nRAlLKDtShaDHdpxSVgx2Hlnf5JEDv3xNWNFHjUGIf3oh8tBrlh4MM4PEAa']
      ['flag-2-sponsor-reserved' '2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AI']
      ['flag-0x80' '2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7CK']
      ['88-overflow' 'zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz']
      ['96-overflow' 'zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz']
  ==
++  test-data-reject
  (none (turn vec-data-reject |=(v=[nam=@t txt=@t] [nam.v =(~ (de-data txt.v))])))
++  test-teeth-data-reject
  (all-false (turn vec-data |=(v=[nam=@t d=data txt=@t] [nam.v =(~ (de-data txt.v))])))
::  --- ids
++  vec-id
  ^-  (list [txt=@t exp=(unit @ud)])
  :~  ['20' [~ 20]]
      ['1234567890123456789' [~ 1.234.567.890.123.456.789]]
      ['9223372036854775807' [~ 9.223.372.036.854.775.807]]
      ['9223372036854775808' ~]
      ['18446744073709551615' ~]
      ['0' ~]
      ['007' ~]
      ['' ~]
      ['12a' ~]
      ['-1' ~]
      ['1.5' ~]
      [' 20' ~]
      ['20 ' ~]
      ['12345678901234567890' ~]
  ==
++  test-parse-id
  (none (turn vec-id |=(v=[txt=@t exp=(unit @ud)] [txt.v =(exp.v (parse-id txt.v))])))
++  test-teeth-parse-id
  %-  all-false
  %+  turn  vec-id
  |=  v=[txt=@t exp=(unit @ud)]
  [txt.v =(?~(exp.v `1 `+(u.exp.v)) (parse-id txt.v))]
::  --- signing keys and names
++  vec-curve
  ^-  (list [nam=@t ugn=@ ok=? fig=(unit @p)])
  :~  ['zero (order 4)' 0x0 | ~]
      ['identity (order 1)' 0x1 | ~]
      ['not a point' 0x2 | ~]
      ['not a point 0xaa' 0xaa | ~]
      ['test ugn' 0x7b0e.22f9.24bf.d30e.a08c.f36a.4e26.74d4.53fe.be19.6ae3.604b.a2d8.1a5d.9f33.9931 & [~ `@p`0xdb33.1657.ab35.02f7.e741.51e5.98c3.a7f2]]
      ['test cry' 0xb571.3a86.8851.bf2a.c702.a089.254c.a801.14dc.dfd6.5b3d.3531.396e.a5fd.1230.ab6a & [~ `@p`0xb6ce.aedd.bd5b.9f77.8898.826b.18f9.eb51]]
      ['33 bytes' 0x1.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000 | ~]
      ['y = -1 (order 2)' 0x7fff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffec | ~]
      ['order 8' 0x7a03.ac92.77fd.c74e.c6cc.392c.fa53.202a.0f67.100d.760b.3cba.4fd8.4d3d.706a.17c7 | ~]
      ['order 8, sign bit' 0xfa03.ac92.77fd.c74e.c6cc.392c.fa53.202a.0f67.100d.760b.3cba.4fd8.4d3d.706a.17c7 | ~]
      ['y = p (non-canonical 0)' 0x7fff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffed | ~]
      ['y = p+1 (non-canonical identity)' 0x7fff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffee | ~]
      ['y = 2^255-1 (non-canonical)' 0x7fff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff | ~]
      ['y = p+1, sign bit' 0xffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffee | ~]
      ['2^256-1' 0xffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff | ~]
      ['identity, sign bit' 0x8000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0000.0001 | ~]
      ['base point' 0x6666.6666.6666.6666.6666.6666.6666.6666.6666.6666.6666.6666.6666.6666.6666.6658 & [~ `@p`0x7ec4.841e.b551.eca8.60a1.3077.b7cf.e53c]]
      ['y = p+3 (non-canonical, a point mod p)' 0x7fff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff.fff0 | ~]
  ==
++  curve-dat  `@`0x1bc.16d6.74ec.8000.0ec0.de38
++  chk-curve
  |=  [nam=@t ugn=@ ok=? fig=(unit @p)]
  ^-  ?
  &(=(ok (on-curve ugn)) =(fig (^fig ugn curve-dat)) =(ok ?=(^ fig)))
++  test-on-curve
  (none (turn vec-curve |=(v=[nam=@t ugn=@ ok=? fig=(unit @p)] [nam.v (chk-curve v)])))
++  test-teeth-on-curve
  %-  all-false
  %-  zing
  %+  turn  vec-curve
  |=  v=[nam=@t ugn=@ ok=? fig=(unit @p)]
  :~  [(cat 3 'ok ' nam.v) (chk-curve v(ok !ok.v))]
      [(cat 3 'fig ' nam.v) (chk-curve v(fig ?~(fig.v `~zod `+(u.fig.v))))]
  ==
++  test-fig-binds-dat
  ::  the same key under another root is another name
  =/  ugn=@  0x7b0e.22f9.24bf.d30e.a08c.f36a.4e26.74d4.53fe.be19.6ae3.604b.a2d8.1a5d.9f33.9931
  %-  none
  :~  ['other-root' !=((fig ugn (make-dat 1 20)) (fig ugn curve-dat))]
      ['other-kelvin' !=((fig ugn (make-dat 2 2.000.000.000.000.000.000)) (fig ugn curve-dat))]
      ['deterministic' =((fig ugn curve-dat) (fig ugn curve-dat))]
  ==
++  test-star-ok
  %-  none
  :~  ['identity' (star-ok ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud)]
      ['galaxy-sponsor' !(star-ok `@p`(add (lsh [3 15] 1) 255))]
      ['star-sponsor' (star-ok `@p`(add (lsh [3 15] 1) 256))]
      ['planet' !(star-ok ~sampel-palnet)]
      ['moon' !(star-ok ~doznec-sampel-palnet)]
      ['galaxy' !(star-ok ~zod)]
      ['too-big' !(star-ok `@p`(bex 128))]
  ==
++  test-fief-ok
  %-  none
  :~  ['ok' (fief-ok .203.0.113.7 31.337 |)]
      ['private-ok' (fief-ok .10.0.0.1 1 |)]
      ['port-0' !(fief-ok .203.0.113.7 0 |)]
      ['port-65535' (fief-ok .203.0.113.7 65.535 |)]
      ['port-65536' !(fief-ok .203.0.113.7 65.536 |)]
      ['zero-net' !(fief-ok .0.1.2.3 1 |)]
      ['multicast' !(fief-ok .224.0.0.1 1 |)]
      ['223' (fief-ok .223.255.255.255 1 |)]
      ['broadcast' !(fief-ok .255.255.255.255 1 |)]
      ['loopback' !(fief-ok .127.0.0.1 1 |)]
      ['loopback-test' (fief-ok .127.0.0.1 1 &)]
      ['zero-net-test' !(fief-ok .0.1.2.3 1 &)]
      ['port-0-test' !(fief-ok .127.0.0.1 0 &)]
  ==
::  --- the test identity (vectors.json `identity`), against the kernel's own cric
++  id-who      `@p`0xdb33.1657.ab35.02f7.e741.51e5.98c3.a7f2
++  id-ugn      `@`0x7b0e.22f9.24bf.d30e.a08c.f36a.4e26.74d4.53fe.be19.6ae3.604b.a2d8.1a5d.9f33.9931
++  id-dat      `@`0x1bc.16d6.74ec.8000.0ec0.de38
++  id-root     `@ud`2.000.000.000.000.000.000
++  id-sgn      `@`0x6425.ed6f.f87b.09e9.3581.9daf.19fd.639c.db69.7427.2038.f85c.c9d4.9c49.c95f.f30a
+$  id-life
  $:  nam=@t  tip=@ud  cry-seed=@  cry=@  ring=@  pas=@  bytes=@ud
      feed=@t  life=@ud  rift=@ud  seed-label=@t
  ==
++  vec-life
  ^-  (list id-life)
  :~  :*  'life1'  2.000.000.000.000.000.111
          0xac59.3a1f.a406.89bf.be88.39b6.9182.0cb2.ec10.6f62.5762.0d51.5b43.0b6f.ad66.948e
          0xb571.3a86.8851.bf2a.c702.a089.254c.a801.14dc.dfd6.5b3d.3531.396e.a5fd.1230.ab6a
          0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80ac.593a.1fa4.0689.bfbe.8839.b691.820c.b2ec.106f.6257.620d.515b.430b.6fad.6694.8e64.25ed.6ff8.7b09.e935.819d.af19.fd63.9cdb.6974.2720.38f8.5cc9.d49c.49c9.5ff3.0a43
          0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
          86
          '0w5L.1rmte.O01LT.wJHeD.p000t.wrNMP.0lyOt.3Z83h.d~vh1.Pric4.6mno8.dX4HI.gqEHq.65JZq.PiAsO.4LqT~.3S4Z9.H0PJu.c~H7e.rriW4.V0sv2.VAWAU.AVa~V.xi6H8.0cmtI.P5BuH.dgbTV.Q5hVp.z3F~8.103i5'
          1  0  'xgw-vector-cry-1'
      ==
      :*  'life3'  2.000.000.000.000.000.333
          0x54b8.9703.9cac.ed7c.8c75.053a.d1c2.a64b.be5e.a2f0.2096.24b8.8ad4.9a0c.3f89.7e1e
          0x9c7e.19ee.3aab.76c9.f011.5737.05c8.4b50.73e8.3d69.f7a7.b399.a880.acd3.1d75.b230
          0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.8054.b897.039c.aced.7c8c.7505.3ad1.c2a6.4bbe.5ea2.f020.9624.b88a.d49a.0c3f.897e.1e64.25ed.6ff8.7b09.e935.819d.af19.fd63.9cdb.6974.2720.38f8.5cc9.d49c.49c9.5ff3.0a43
          0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
          86
          '0w2Tw.JHeDp.02CXM.mRDjI.w00eM.dUUpw.5iUBM.esHeR.Yz7k5.eJ72F.AK-nG.bM89o.AK8Hk.CwM~y.nUup2.nJr~x.X2uAR.wpSL6.vRzDd.JFt2s.wefxs.Otisi.sBvYM.F3lA0.6xstI.P5BuH.dgbTV.Q5hVp.z3F~8.103i5'
          3  1  'xgw-vector-cry-3'
      ==
  ==
++  chk-life
  |=  v=id-life
  ^-  (list [@t ?])
  =/  n  |=(t=@t (rap 3 ~[nam.v ' ' t]))
  :~  [(n 'who-hex') =(`@`id-who `@`0xdb33.1657.ab35.02f7.e741.51e5.98c3.a7f2)]
      [(n 'sgn-seed') =(id-sgn (shax 'xgw-vector-sgn-0'))]
      [(n 'ugn-of-seed') =(id-ugn pub:(luck:ed:crypto id-sgn))]
      [(n 'cry-seed') =(cry-seed.v (shax seed-label.v))]
      [(n 'cry-of-seed') =(cry.v pub:(luck:ed:crypto cry-seed.v))]
      [(n 'dat') =(id-dat (make-dat 1 id-root))]
      [(n 'make-pass') =(pas.v (make-pass id-ugn cry.v id-dat tip.v))]
      [(n 'pass-bytes') =(bytes.v (met 3 pas.v))]
      [(n 'split-pass') =(`[id-ugn cry.v id-dat tip.v] (split-pass pas.v))]
      [(n 'fig') =(`id-who (fig id-ugn id-dat))]
      [(n 'star-ok') (star-ok id-who)]
      ::  SPEC 4.1: the ring is the pass layout with the seeds and 'C'
      :-  (n 'ring-layout')
      =(ring.v (can 0 ~[[8 'C'] [256 id-sgn] [256 cry-seed.v] (mat id-dat) [(met 0 tip.v) tip.v]]))
      ::  the kernel agrees: ring -> pass, pass -> name
      [(n 'kernel-nol') =(pas.v pub:ex:(nol:nu:cric:crypto ring.v))]
      [(n 'kernel-fig') =(`@`id-who `@`fig:ex:(com:nu:cric:crypto pas.v))]
      :-  (n 'feed')
      =([[%2 ~] id-who rift.v [[life.v ring.v] ~]] (cue (slav %uw feed.v)))
  ==
++  test-identity
  (none (zing (turn vec-life chk-life)))
++  test-teeth-identity
  ::  each corrupted field must break at least one check
  %-  none
  %-  zing
  %+  turn  vec-life
  |=  v=id-life
  =/  broke  |=(w=id-life (lien (chk-life w) |=([@t ok=?] !ok)))
  :~  [(cat 3 'tip ' nam.v) (broke v(tip +(tip.v)))]
      [(cat 3 'cry-seed ' nam.v) (broke v(cry-seed (mix 1 cry-seed.v)))]
      [(cat 3 'cry ' nam.v) (broke v(cry (mix 1 cry.v)))]
      [(cat 3 'ring ' nam.v) (broke v(ring (mix (bex 300) ring.v)))]
      [(cat 3 'pas ' nam.v) (broke v(pas (mix (bex 300) pas.v)))]
      [(cat 3 'bytes ' nam.v) (broke v(bytes +(bytes.v)))]
      [(cat 3 'life ' nam.v) (broke v(life +(life.v)))]
      [(cat 3 'rift ' nam.v) (broke v(rift +(rift.v)))]
  ==
++  test-identity-data
  %-  none
  :~  ['life1-data' =(`[id-ugn 0xb571.3a86.8851.bf2a.c702.a089.254c.a801.14dc.dfd6.5b3d.3531.396e.a5fd.1230.ab6a ~] (de-data '2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG'))]
      ['life1-data-fief' =(`[id-ugn 0xb571.3a86.8851.bf2a.c702.a089.254c.a801.14dc.dfd6.5b3d.3531.396e.a5fd.1230.ab6a `[.203.0.113.7 31.337]] (de-data '2RHuiDo9rr1vo2kylhbxmqyKatQeHD3s8SaV2nRAlLKDtShaDHdpxSVgx2Hlnf5JEDv3xNWNFHjUGIf3oh8tBrlh4MM4PEAb'))]
  ==
::  --- +split-pass is total (SPEC 2.2); none of these may crash
++  test-split-pass-hostile
  =/  good=@  pas:(snag 0 vec-life)
  =/  sp  (need (split-pass good))
  %-  none
  :~  ['zero' =(~ (split-pass 0))]
      ['just-c' =(~ (split-pass 'c'))]
      ['wrong-suite' =(~ (split-pass (add 1 good)))]
      ['ring-not-pass' =(~ (split-pass ring:(snag 0 vec-life)))]
      ::  a 33-bit zero run at bit 520 (bails +rub and com:nu:cric)
      ['zero-run-33' =(~ (split-pass (can 0 ~[[520 good] [33 0] [1 1] [40 0xff.ffff.ffff]])))]
      ['exactly-520-bits' =(~ (split-pass (end [0 520] good)))]
      ['89-bytes' =(~ (split-pass (can 3 ~[[65 good] [24 (dec (bex 192))]])))]
      ['no-xtr' =(`[ugn.sp cry.sp dat.sp 0] (split-pass (make-pass ugn.sp cry.sp dat.sp 0)))]
      ['round-trip' =(good (make-pass sp))]
      ['dat-over-104-bits' =(~ (split-pass (make-pass ugn.sp cry.sp (bex 104) 5)))]
      ['dat-104-bits' =(`[ugn.sp cry.sp (dec (bex 104)) 5] (split-pass (make-pass ugn.sp cry.sp (dec (bex 104)) 5)))]
  ==
--
