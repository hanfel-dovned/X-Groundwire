::  lib/x-codec.hoon: dat, pass, name, base62, <data>, ids.  pure, total.
::
/-  *x
|%
++  dom            %x
++  kelvin         1
++  max-id         (dec (bex 63))
++  max-events     32
++  max-pass-bits  704                          ::  88 bytes
++  max-dat-bits   104
::  +mat-at: bounded +mat reader; never calls +rub
::
++  mat-at
  |=  [a=@ m=@ud pos=@ud cap=@ud]
  ^-  (unit [wid=@ud val=@])
  =/  c=@ud  0
  |-  ^-  (unit [wid=@ud val=@])
  ?:  (gth c 8)  ~
  ?:  (gte (add pos c) m)  ~
  ?:  =(0 (cut 0 [(add pos c) 1] a))  $(c +(c))
  ?:  =(0 c)  `[1 0]
  =/  b=@ud  (add (bex (dec c)) (cut 0 [(add pos +(c)) (dec c)] a))
  ?:  (gth b cap)  ~
  =/  wid=@ud  (add (add c c) b)
  ?:  (gth (add pos wid) m)  ~
  `[wid (cut 0 [(add pos (add c c)) b] a)]
++  make-dat
  |=  [kel=@ud id=@ud]
  ^-  @
  (can 0 ~[(mat dom) (mat kel) (mat id)])
++  parse-dat
  |=  dat=@
  ^-  (unit [kel=@ud id=@ud])
  =/  m  (met 0 dat)
  ?:  (gth m max-dat-bits)  ~
  ?~  a=(mat-at dat m 0 8)  ~
  ?.  =(dom val.u.a)  ~
  ?~  b=(mat-at dat m wid.u.a 8)  ~
  =/  p  (add wid.u.a wid.u.b)
  ?~  c=(mat-at dat m p 63)  ~
  ?.  =(m (add p wid.u.c))  ~
  ?:  =(0 val.u.c)  ~
  ?.  =(dat (make-dat val.u.b val.u.c))  ~
  `[val.u.b val.u.c]
++  make-pass
  |=  [ugn=@ cry=@ dat=@ xtr=@]
  ^-  @
  %+  can  0
  :*  [8 'c']  [256 ugn]  [256 cry]  (mat dat)
      ?:(=(0 xtr) ~ [[(met 0 xtr) xtr] ~])
  ==
++  split-pass
  |=  pas=@
  ^-  (unit [ugn=@ cry=@ dat=@ xtr=@])
  ?.  =('c' (end 3 pas))  ~
  =/  m  (met 0 pas)
  ?:  |((lte m 520) (gth m max-pass-bits))  ~
  ?~  d=(mat-at pas m 520 max-dat-bits)  ~
  =/  ugn  (cut 3 [1 32] pas)
  =/  cry  (cut 3 [33 32] pas)
  =/  xtr  (rsh [0 (add 520 wid.u.d)] pas)
  ?.  =(pas (make-pass ugn cry val.u.d xtr))  ~
  `[ugn cry val.u.d xtr]
::  +on-curve: a usable signing key: 32 bytes, canonical y (below p), decodes,
::  and is not of small order (8P is not the identity, whose encoding is 1)
::
++  on-curve
  |=  ugn=@
  ^-  ?
  ?:  (gth (met 3 ugn) 32)  |
  ?:  (gte (end [0 255] ugn) (sub (bex 255) 19))  |
  =/  dbl  |=(a=@ (mole |.(`@`(point-add:ed:crypto `@uxpoint`a `@uxpoint`a))))
  ?~  a=(dbl ugn)  |
  ?~  b=(dbl u.a)  |
  ?~  c=(dbl u.b)  |
  !=(1 u.c)
++  fig
  |=  [ugn=@ dat=@]
  ^-  (unit @p)
  ?.  (on-curve ugn)  ~
  =/  mit  (shax (can 3 [32 ugn] [(met 3 dat) dat] ~))
  ``@p`(shaf %cfig (scap:ed:crypto `@uxpoint`ugn `@uxscalar`mit))
::  +star-ok: a comet (65 to 128 bits) whose numeric sponsor is not a galaxy.
::  +clan:title is not used: it crashes on an atom over 128 bits
::
++  star-ok
  |=  who=@p
  ^-  ?
  =/  m  (met 0 who)
  &((gth m 64) (lte m 128) (gte (end 4 who) 256))
++  fief-ok
  |=  [ip=@if port=@ud test=?]
  ^-  ?
  ?.  &((gte port 1) (lte port 65.535))  |
  =/  top  (rsh [3 3] ip)
  ?:  |(=(0 top) (gte top 224))  |
  |(test !=(127 top))
::  base62: digits 0-9 A-Z a-z, most significant first, fixed length
::
++  b62-val
  |=  c=@
  ^-  (unit @ud)
  ?:  &((gte c '0') (lte c '9'))  `(sub c '0')
  ?:  &((gte c 'A') (lte c 'Z'))  `(add 10 (sub c 'A'))
  ?:  &((gte c 'a') (lte c 'z'))  `(add 36 (sub c 'a'))
  ~
++  b62-chr
  |=  d=@ud
  ^-  @
  ?:  (lth d 10)  (add '0' d)
  ?:  (lth d 36)  (add 'A' (sub d 10))
  (add 'a' (sub d 36))
++  b62-encode
  |=  [a=@ len=@ud]
  ^-  (unit @t)
  =|  out=(list @)
  |-  ^-  (unit @t)
  ?:  =(0 len)  ?.(=(0 a) ~ `(rep 3 out))
  $(a (div a 62), len (dec len), out [(b62-chr (mod a 62)) out])
++  b62-decode
  |=  t=@t
  ^-  (unit @)
  =/  n  (met 3 t)
  ?:  |(=(0 n) (gth n 96))  ~
  =/  i=@ud  0
  =/  acc=@  0
  |-  ^-  (unit @)
  ?:  =(i n)  `acc
  ?~  v=(b62-val (cut 3 [i 1] t))  ~
  $(i +(i), acc (add (mul 62 acc) u.v))
++  en-data
  |=  d=data
  ^-  @t
  =/  a=@
    %+  can  3
    ^-  (list [@ud @])
    :*  [1 ?~(fief.d 0 1)]  [32 ugn.d]  [32 cry.d]
        ?~(fief.d ~ ~[[4 ip.u.fief.d] [2 port.u.fief.d]])
    ==
  (need (b62-encode a ?~(fief.d 88 96)))
++  de-data
  |=  t=@t
  ^-  (unit data)
  =/  n  (met 3 t)
  ?.  |(=(88 n) =(96 n))  ~
  ?~  a=(b62-decode t)  ~
  =/  hf=?  =(96 n)
  ?:  (gth (met 3 u.a) ?:(hf 71 65))  ~
  ?.  =((end 3 u.a) ?:(hf 1 0))  ~
  =/  d=data
    :+  (cut 3 [1 32] u.a)  (cut 3 [33 32] u.a)
    ?.  hf  ~
    `[`@if`(cut 3 [65 4] u.a) `@ud`(cut 3 [69 2] u.a)]
  ?.  =(t (en-data d))  ~
  `d
++  parse-id
  |=  t=@t
  ^-  (unit @ud)
  =/  n  (met 3 t)
  ?:  |(=(0 n) (gth n 19))  ~
  ?:  =('0' (end 3 t))  ~
  =/  i=@ud  0
  =/  acc=@ud  0
  |-  ^-  (unit @ud)
  ?:  =(i n)  ?:((gth acc max-id) ~ `acc)
  =/  c  (cut 3 [i 1] t)
  ?.  &((gte c '0') (lte c '9'))  ~
  $(i +(i), acc (add (mul 10 acc) (sub c '0')))
--
