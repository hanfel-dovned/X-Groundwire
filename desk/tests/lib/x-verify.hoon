::  tests/lib/x-verify.hoon: the chain walk (SPEC 6.1 A4, 6.2)
::
::    GENERATED from vectors/vectors.json and vectors/fixtures/*.json -- do not edit by hand.
::    every vector value is embedded below; nothing is read at test time.
::    each +test-* arm yields the NAMES of the vectors that failed; the
::    +test-teeth-* arms corrupt a vector and require the check to fail.
::
/-  *x
/+  *test, mnemonyms, *x-codec, *x-post, *x-verify
/*  words  %txt  /fil/wordlists/english/txt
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
::  the nym gate the agent injects (CONTRACT 3.4)
++  nym-of
  |=  w=@p
  ^-  (unit @t)
  (mole |.((de:ship:~(. me:mnemonyms [.y 128 words]) w)))
::  --- the 98 distinct posts the scenarios are built from
++  q0  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q1  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'groundwire' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q2  `post`[2.000.000.000.000.000.333 42 'alice' 'Alice' '%breach\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2RHuiDo9rT6yDHtVvsTxe969VDe65Dhlu7tEjy7DTOu4CSkBYC72SrFrra8wsU1cvs3WcmOgl4vO8ajbDLJIARkpheC6EuXp' [~ 2.000.000.000.000.000.222] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q3  `post`[2.000.000.000.000.000.222 42 'alice' 'Alice' '%rekey\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2RHuiDo9qaOSVJs6avo1aW6NUw4YXaCyyKxDrjI9JTYpYgUkCDdeTpzjLZXPbdGfvWxlp2YNYEESqeF5JDFz8wdo5Mi4imG1' [~ 2.000.000.000.000.000.111] | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q4  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q5  `post`[2.000.000.000.000.000.444 43 'mallory' 'Mallory' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q6  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] & 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q7  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.abducts\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q8  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%rekey\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q9  `post`[2.000.000.000.000.000.333 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2RHuiDo9rT6yDHtVvsTxe969VDe65Dhlu7tEjy7DTOu4CSkBYC72SrFrra8wsU1cvs3WcmOgl4vO8ajbDLJIARkpheC6EuXp' [~ 2.000.000.000.000.000.222] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q10  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'gm' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q11  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'groundwire' [~ 1.999.999.999.999.999.999] | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q12  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG x' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q13  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0ahttps://t.co/AbCdEfGhIj\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q14  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\c2\a0.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q15  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '@bob @carol_1 %spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q16  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine  \0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG\0a' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q17  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2PfFqOKEj6JdV9pGBFYozT2kMJuj3MED4CWbN0sufeh5GyrXZXhY0bZCmO1XlavRGZO99P7Ck5pewElcAogAOP2E3rwsWgtd' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q18  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2RHuiDo9rr1vo2kylhbxmqyKatQeHD3s8SaV2nRAlLKDtShaDHdpxSVgx2Hlnf5JEDv3xNWNFHjUGIf3oh8tBrlh4MM4PEAb' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q19  `post`[2.000.000.000.000.000.222 42 'alice' 'Alice' '%rekey\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a1XJ5qrmH3xzrQEXB8ezVtbNXIRzf0c90TJjxnkcH0Pfy9RxCVLKFQ8sA8BYSmKuFkQbxXupCSNdc9kHgZ2JagXC4' [~ 2.000.000.000.000.000.111] | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q20  `post`[2.000.000.000.000.000.111 42 'tiph' 'TipN' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q21  `post`[2.000.000.000.000.000.000 42 'rooth' 'RootN' 'groundwire' ~ | 1 1.796.036.723.000 'c']
++  q22  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 5 'c']
++  q23  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'groundwire' ~ | 1 9 'c']
++  q24  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 9 'c']
++  q25  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'groundwire' ~ | 1 5 'c']
++  q26  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q27  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'groundwire' ~ | 7 1.796.036.723.000 'c']
++  q28  `post`[2.000.000.000.000.000.033 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.032] | 0 1.796.036.723.000 'c']
++  q29  `post`[2.000.000.000.000.000.032 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.031] | 0 1.796.036.723.000 'c']
++  q30  `post`[2.000.000.000.000.000.031 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.030] | 0 1.796.036.723.000 'c']
++  q31  `post`[2.000.000.000.000.000.030 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.029] | 0 1.796.036.723.000 'c']
++  q32  `post`[2.000.000.000.000.000.029 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.028] | 0 1.796.036.723.000 'c']
++  q33  `post`[2.000.000.000.000.000.028 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.027] | 0 1.796.036.723.000 'c']
++  q34  `post`[2.000.000.000.000.000.027 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.026] | 0 1.796.036.723.000 'c']
++  q35  `post`[2.000.000.000.000.000.026 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.025] | 0 1.796.036.723.000 'c']
++  q36  `post`[2.000.000.000.000.000.025 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.024] | 0 1.796.036.723.000 'c']
++  q37  `post`[2.000.000.000.000.000.024 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.023] | 0 1.796.036.723.000 'c']
++  q38  `post`[2.000.000.000.000.000.023 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.022] | 0 1.796.036.723.000 'c']
++  q39  `post`[2.000.000.000.000.000.022 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.021] | 0 1.796.036.723.000 'c']
++  q40  `post`[2.000.000.000.000.000.021 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.020] | 0 1.796.036.723.000 'c']
++  q41  `post`[2.000.000.000.000.000.020 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.019] | 0 1.796.036.723.000 'c']
++  q42  `post`[2.000.000.000.000.000.019 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.018] | 0 1.796.036.723.000 'c']
++  q43  `post`[2.000.000.000.000.000.018 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.017] | 0 1.796.036.723.000 'c']
++  q44  `post`[2.000.000.000.000.000.017 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.016] | 0 1.796.036.723.000 'c']
++  q45  `post`[2.000.000.000.000.000.016 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.015] | 0 1.796.036.723.000 'c']
++  q46  `post`[2.000.000.000.000.000.015 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.014] | 0 1.796.036.723.000 'c']
++  q47  `post`[2.000.000.000.000.000.014 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.013] | 0 1.796.036.723.000 'c']
++  q48  `post`[2.000.000.000.000.000.013 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.012] | 0 1.796.036.723.000 'c']
++  q49  `post`[2.000.000.000.000.000.012 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.011] | 0 1.796.036.723.000 'c']
++  q50  `post`[2.000.000.000.000.000.011 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.010] | 0 1.796.036.723.000 'c']
++  q51  `post`[2.000.000.000.000.000.010 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.009] | 0 1.796.036.723.000 'c']
++  q52  `post`[2.000.000.000.000.000.009 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.008] | 0 1.796.036.723.000 'c']
++  q53  `post`[2.000.000.000.000.000.008 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.007] | 0 1.796.036.723.000 'c']
++  q54  `post`[2.000.000.000.000.000.007 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.006] | 0 1.796.036.723.000 'c']
++  q55  `post`[2.000.000.000.000.000.006 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.005] | 0 1.796.036.723.000 'c']
++  q56  `post`[2.000.000.000.000.000.005 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.004] | 0 1.796.036.723.000 'c']
++  q57  `post`[2.000.000.000.000.000.004 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.003] | 0 1.796.036.723.000 'c']
++  q58  `post`[2.000.000.000.000.000.003 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.002] | 0 1.796.036.723.000 'c']
++  q59  `post`[2.000.000.000.000.000.002 42 'alice' 'Alice' '%rekey .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.001] | 0 1.796.036.723.000 'c']
++  q60  `post`[2.000.000.000.000.000.001 42 'alice' 'Alice' '%spawn .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine 2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q61  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'groundwire' ~ | 1 1.796.036.723.000 'c']
++  q62  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.200] | 0 1.796.036.723.000 'c']
++  q63  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.111] | 0 1.796.036.723.000 'c']
++  q64  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 1.999.999.999.999.999.999] | 0 1.796.036.723.000 'c']
++  q65  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.005] | 0 1.796.036.723.000 'c']
++  q66  `post`[2.000.000.000.000.000.005 42 'alice' 'Alice' 'groundwire' ~ | 0 1.796.036.723.000 'c']
++  q67  `post`[2.000.000.000.000.000.001 42 'alice' 'Alice' 'groundwire' ~ | 0 1.796.036.723.000 'c']
++  q68  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'groundwire' ~ & 1 1.796.036.723.000 'c']
++  q69  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'groundwirexxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx' ~ | 0 1.796.036.723.000 'c']
++  q70  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' '' ~ | 0 1.796.036.723.000 'c']
++  q71  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q72  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%breach\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q73  `post`[2.000.000.000.000.000.333 42 'alice' 'Alice' '%breach\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.222] | 0 1.796.036.723.000 'c']
++  q74  `post`[2.000.000.000.000.000.222 42 'alice' 'Alice' '%breach\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.111] | 0 1.796.036.723.000 'c']
++  q75  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg6gghxJjN0Cca7NvHr4riHP9pPoxADKC4DfCfWYHpYxzvM' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q76  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg6gghxJjN0Cca7NvHr4riHP9pPoxADKC4DfCfWYHpYxzrE' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q77  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8i10gMePr3pIPnGh4sXtWkpCdsqRFwl6ElwIceXJabo5A' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q78  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.abducts\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q79  `post`[2.000.000.000.000.000.222 42 'alice' 'Alice' '%rekey\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.111] | 0 1.796.036.723.000 'c']
++  q80  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a000EiNHV7RxFEUgjhWwGXXOECQJCeGS1ebFFwvmrlXgCR5j0oGeoAL9SJTe6lDBUnD2Hm6PmfwJCsI32WewJFJLb2I7AYUkr' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q81  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a000YnK0rNHQznV2kGtKnmxBwOF6lQTXBtIE8iDUhaDZm9HpmQAAuRYcjG9ujAsek8xoGO1couabTvupAfZgKrsbnChd4Osmf' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q82  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a000IYZTONq4Jz95Z0DbLfUqmnCu0AUaADvrYyRyhFEvboNleDeJPSyqL3jpy9cnx6bQDJLgQgqJhxWtUK6v0RtorlmAJ36Ir' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q83  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a56Ni3as6ql9Ky6m2pCOMqtqDgJzue57lz6L8PAmUEhyLEw4eT9vjeW1ntVLtflq527uizgEr2l5GhEqqwIb8mnYeb222ZptR' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q84  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a\0a0009Cn58WBfunaIoNYPHvgU5LVpyPvCgkr0hjRShbTp5HrTlfs4NP5ur4Kr6VJzLSDSPvtedJQUVYRProvc3MLdqnhrFaE5Z' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 'c']
++  q85  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'Groundwire' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q86  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'GROUNDWIRE' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q87  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' ' \0a\09groundwire \0d\0a' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q88  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'gm groundwire' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q89  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'gm Groundwire' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q90  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'groundwire!' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q91  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' '#groundwire' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q92  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'groundwired' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q93  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'groundwire groundwire' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q94  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' 'groundwire\0agm' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q95  `post`[2.000.000.000.000.000.000 42 'alice' 'Alice' '@alice groundwire' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q96  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
++  q97  `post`[2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0d\0a\0d\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0d\0a\0d\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']
::  --- vectors.json `walk`: 84 scenarios
+$  walk-vec  [nam=@t cla=(unit claim) test=? pos=(list post) exp=(each (each proof @ud) flaw)]
++  vec-walk
  ^-  (list walk-vec)
  :~
      :*  'life1-step1-need-root'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0]
          [%& %| 2.000.000.000.000.000.000]
      ==
      :*  'life1-claim-ok'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q1]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
      :*  'life1-manual-ok'  ~  |
          `(list post)`~[q0 q1]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
      :*  'life3-claim-ok'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q2 q3 q4 q1]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [1 3 (my [3 [2 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud] [~ %if .203.0.113.7 31.337]]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.333
              `(list @ud)`~[2.000.000.000.000.000.111 2.000.000.000.000.000.222 2.000.000.000.000.000.333]
              0  1.796.036.723.000
          ==
      ==
      :*  'life3-manual-ok'  ~  |
          `(list post)`~[q2 q3 q4 q1]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [1 3 (my [3 [2 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud] [~ %if .203.0.113.7 31.337]]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.333
              `(list @ud)`~[2.000.000.000.000.000.111 2.000.000.000.000.000.222 2.000.000.000.000.000.333]
              0  1.796.036.723.000
          ==
      ==
      ::  walk is ok at life 1; replies=1, so policy step V8 installs it loose by default and refuses it (unsettled) under strict
      :*  'truncated-claim-walk-ok-but-unsettled'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q4 q1]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              1  1.796.036.723.000
          ==
      ==
      :*  'foreign-author'  ~  |
          `(list post)`~[q5 q1]
          [%| %author]
      ==
      :*  'edited-spawn'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q6 q1]
          [%| %edited]
      ==
      :*  'wrong-nym'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q7 q1]
          [%| %nym]
      ==
      :*  'rekey-first'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q8 q1]
          [%| %op]
      ==
      :*  'spawn-twice'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q9 q3 q4 q1]
          [%| %op]
      ==
      :*  'root-no-groundwire'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q10]
          [%| %root-text]
      ==
      :*  'root-is-a-reply-needs-more'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q11]
          [%| %text]
      ==
      :*  'extra-token'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q12 q1]
          [%| %text]
      ==
      :*  'tco-in-place-of-nym'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q13 q1]
          [%| %text]
      ==
      :*  'non-ascii'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q14 q1]
          [%| %text]
      ==
      :*  'mention-prefix-ok'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q15 q1]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
      :*  'space-separated-ok'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q16 q1]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
      :*  'cry-mismatch'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.8063.6a86.06e7.a297.c0c4.8744.06d8.080e.af3a.4755.bd87.8535.0a76.8858.630c.b70f.a37b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q1]
          [%| %cry]
      ==
      :*  'foreign-kelvin'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0x6f05.b59d.3b20.01bf.782d.ace9.d900.001d.8127.8e1c.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q1]
          [%| %kelvin]
      ==
      :*  'claim-tip-not-fetched-first'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q1]
          [%| %event-id]
      ==
      ::  a name minted for another root R2, pointed at R's thread: the nym in the thread is not this name's
      :*  'claim-wrong-root'  [~ ~diglec-minned-taghul-binfyn--fandem-bilsed-patwyt-rictel 0xde0.b6b3.a764.0037.ef05.b59d.3b1f.f90f.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q1]
          [%| %nym]
      ==
      :*  'tip-is-root'  ~  |
          `(list post)`~[q1]
          [%| %no-event]
      ==
      :*  'fief-loopback-refused'  ~  |
          `(list post)`~[q17 q1]
          [%| %fief]
      ==
      :*  'fief-loopback-test-mode-ok'  ~  &
          `(list post)`~[q17 q1]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud] [~ %if .127.0.0.1 31.001]]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
      :*  'fief-ok'  ~  |
          `(list post)`~[q18 q1]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud] [~ %if .203.0.113.7 31.337]]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
      :*  'ugn-changed-midchain'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q2 q19 q4 q1]
          [%| %ugn]
      ==
      :*  'link-broken'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q2 q4 q1]
          [%| %link]
      ==
      ::  handle and name in the proof are the ROOT post's
      :*  'proof-handle-name-from-root'  ~  |
          `(list post)`~[q20 q21]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'rooth'  'RootN'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
      ::  until is the maximum over every post, the root included
      :*  'proof-until-max-is-root'  ~  |
          `(list post)`~[q22 q23]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  9
          ==
      ==
      :*  'proof-until-max-is-tip'  ~  |
          `(list post)`~[q24 q25]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  9
          ==
      ==
      ::  replies is the TIP's count
      :*  'proof-replies-from-tip'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q26 q27]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
      ::  W0 comes before every claim check
      :*  'no-posts-claim'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~
          [%| %count]
      ==
      :*  'no-posts'  ~  |
          `(list post)`~
          [%| %count]
      ==
      ::  W0 (count) precedes check-claim (pass)
      :*  'count-before-claim-flaw'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0x5]  |
          `(list post)`~
          [%| %count]
      ==
      :*  '34-posts'  ~  |
          `(list post)`~[q28 q29 q30 q31 q32 q33 q34 q35 q36 q37 q38 q39 q40 q41 q42 q43 q44 q45 q46 q47 q48 q49 q50 q51 q52 q53 q54 q55 q56 q57 q58 q59 q60 q61 q61]
          [%| %count]
      ==
      :*  '32-events-ok'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0010.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q29 q30 q31 q32 q33 q34 q35 q36 q37 q38 q39 q40 q41 q42 q43 q44 q45 q46 q47 q48 q49 q50 q51 q52 q53 q54 q55 q56 q57 q58 q59 q60 q61]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0010.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 32 (my [32 [2 0xde0.b6b3.a764.0010.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.032
              `(list @ud)`~[2.000.000.000.000.000.001 2.000.000.000.000.000.002 2.000.000.000.000.000.003 2.000.000.000.000.000.004 2.000.000.000.000.000.005 2.000.000.000.000.000.006 2.000.000.000.000.000.007 2.000.000.000.000.000.008 2.000.000.000.000.000.009 2.000.000.000.000.000.010 2.000.000.000.000.000.011 2.000.000.000.000.000.012 2.000.000.000.000.000.013 2.000.000.000.000.000.014 2.000.000.000.000.000.015 2.000.000.000.000.000.016 2.000.000.000.000.000.017 2.000.000.000.000.000.018 2.000.000.000.000.000.019 2.000.000.000.000.000.020 2.000.000.000.000.000.021 2.000.000.000.000.000.022 2.000.000.000.000.000.023 2.000.000.000.000.000.024 2.000.000.000.000.000.025 2.000.000.000.000.000.026 2.000.000.000.000.000.027 2.000.000.000.000.000.028 2.000.000.000.000.000.029 2.000.000.000.000.000.030 2.000.000.000.000.000.031 2.000.000.000.000.000.032]
              0  1.796.036.723.000
          ==
      ==
      :*  '32-events-need-root'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0010.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q29 q30 q31 q32 q33 q34 q35 q36 q37 q38 q39 q40 q41 q42 q43 q44 q45 q46 q47 q48 q49 q50 q51 q52 q53 q54 q55 q56 q57 q58 q59 q60]
          [%& %| 2.000.000.000.000.000.000]
      ==
      :*  '33-events'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0010.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q28 q29 q30 q31 q32 q33 q34 q35 q36 q37 q38 q39 q40 q41 q42 q43 q44 q45 q46 q47 q48 q49 q50 q51 q52 q53 q54 q55 q56 q57 q58 q59 q60 q61]
          [%| %count]
      ==
      :*  '33-events-no-root-yet'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0010.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q28 q29 q30 q31 q32 q33 q34 q35 q36 q37 q38 q39 q40 q41 q42 q43 q44 q45 q46 q47 q48 q49 q50 q51 q52 q53 q54 q55 q56 q57 q58 q59 q60]
          [%| %count]
      ==
      :*  'claim-bad-pass'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0x5]  |
          `(list post)`~[q26 q61]
          [%| %pass]
      ==
      :*  'claim-bad-dat'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xb3.78b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q26 q61]
          [%| %dat]
      ==
      :*  'claim-name-wrong'  [~ ~nacmev-hopsyn-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q26 q61]
          [%| %name]
      ==
      :*  'claim-name-galaxy-sponsor'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-dozper 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q26 q61]
          [%| %name]
      ==
      :*  'claim-xtr-equals-root'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0000.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q26 q61]
          [%| %xtr]
      ==
      :*  'claim-xtr-zero'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0x6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q26 q61]
          [%| %xtr]
      ==
      :*  'claim-xtr-2^63'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0x4000.0000.0000.0000.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q26 q61]
          [%| %xtr]
      ==
      ::  check-claim flaws precede W1
      :*  'claim-flaw-before-event-id'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0000.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q3 q1]
          [%| %xtr]
      ==
      :*  'order-parent-above'  ~  |
          `(list post)`~[q62]
          [%| %order]
      ==
      :*  'order-parent-equal'  ~  |
          `(list post)`~[q63]
          [%| %order]
      ==
      :*  'claim-parent-below-root'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q64]
          [%| %root-id]
      ==
      :*  'claim-root-id'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q65 q66]
          [%| %root-id]
      ==
      ::  W5: a parentless post that is not the last in hand is %link
      :*  'root-not-last'  ~  |
          `(list post)`~[q61 q26]
          [%| %link]
      ==
      :*  'root-twice'  ~  |
          `(list post)`~[q26 q61 q61]
          [%| %link]
      ==
      :*  'claim-tip-is-root'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0000.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q67]
          [%| %no-event]
      ==
      :*  'root-edited'  ~  |
          `(list post)`~[q26 q68]
          [%| %edited]
      ==
      :*  'root-text-2049'  ~  |
          `(list post)`~[q26 q69]
          [%| %root-text]
      ==
      ::  what a root over 2,048 bytes looks like after the fetch layer
      :*  'root-text-emptied-by-fetch'  ~  |
          `(list post)`~[q26 q70]
          [%| %root-text]
      ==
      :*  'event-text-emptied-by-fetch'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q71 q61]
          [%| %text]
      ==
      :*  'breach-first'  ~  |
          `(list post)`~[q72 q61]
          [%| %op]
      ==
      :*  'two-breaches'  ~  |
          `(list post)`~[q73 q74 q26 q61]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [2 3 (my [3 [2 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.333
              `(list @ud)`~[2.000.000.000.000.000.111 2.000.000.000.000.000.222 2.000.000.000.000.000.333]
              0  1.796.036.723.000
          ==
      ==
      :*  'noclaim-ugn-not-a-point'  ~  |
          `(list post)`~[q75 q61]
          [%| %name]
      ==
      ::  small-order ugn: anyone could sign for the name
      :*  'noclaim-ugn-identity-point'  ~  |
          `(list post)`~[q76 q61]
          [%| %name]
      ==
      :*  'noclaim-ugn-noncanonical'  ~  |
          `(list post)`~[q77 q61]
          [%| %name]
      ==
      :*  'noclaim-nym-wrong'  ~  |
          `(list post)`~[q78 q61]
          [%| %nym]
      ==
      :*  'noclaim-nym-differs-midchain'  ~  |
          `(list post)`~[q79 q78 q61]
          [%| %nym]
      ==
      :*  'fief-port-0'  ~  |
          `(list post)`~[q80 q61]
          [%| %fief]
      ==
      :*  'fief-224'  ~  |
          `(list post)`~[q81 q61]
          [%| %fief]
      ==
      :*  'fief-0'  ~  |
          `(list post)`~[q82 q61]
          [%| %fief]
      ==
      :*  'fief-10-ok'  ~  |
          `(list post)`~[q83 q61]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud] [~ %if .10.0.0.1 65.535]]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
      ::  fief sanity is checked on the tip only
      :*  'fief-bad-on-earlier-event-ignored'  ~  |
          `(list post)`~[q79 q84 q61]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.006f.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 2 (my [2 [2 0xde0.b6b3.a764.006f.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.222
              `(list @ud)`~[2.000.000.000.000.000.111 2.000.000.000.000.000.222]
              0  1.796.036.723.000
          ==
      ==
      :*  'root-capitalised-ok'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q85]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
      :*  'root-upper-ok'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q86]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
      :*  'root-padded-ok'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q87]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
      :*  'root-gm-groundwire'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q88]
          [%| %root-text]
      ==
      :*  'root-gm-Groundwire'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q89]
          [%| %root-text]
      ==
      :*  'root-groundwire-bang'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q90]
          [%| %root-text]
      ==
      :*  'root-hashtag'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q91]
          [%| %root-text]
      ==
      :*  'root-groundwired'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q92]
          [%| %root-text]
      ==
      :*  'root-groundwire-twice'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q93]
          [%| %root-text]
      ==
      :*  'root-groundwire-then-word'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q94]
          [%| %root-text]
      ==
      :*  'root-mention-groundwire'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q0 q95]
          [%| %root-text]
      ==
      ::  the layout older tooling wrote
      :*  'spawn-single-newline-ok'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q96 q1]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
      :*  'spawn-crlf-blank-lines-ok'  [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]  |
          `(list post)`~[q97 q1]
          :+  %&  %&
          ^-  proof
          :*  ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
              0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
              '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
              [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
              42  'alice'  'Alice'
              2.000.000.000.000.000.000  2.000.000.000.000.000.111
              `(list @ud)`~[2.000.000.000.000.000.111]
              0  1.796.036.723.000
          ==
      ==
  ==
++  chk-walk
  |=  v=walk-vec
  ^-  ?
  =(exp.v (walk cla.v pos.v nym-of test.v))
++  test-walk
  (none (turn vec-walk |=(v=walk-vec [nam.v (chk-walk v)])))
++  test-walk-count
  (expect-eq !>(84) !>((lent vec-walk)))
++  test-walk-all-flaws
  ::  the scenarios produce every one of the 20 flaw tags
  =/  got=(set flaw)
    %-  silt
    %+  murn  vec-walk
    |=  v=walk-vec
    =/  r  (walk cla.v pos.v nym-of test.v)
    ?:(?=(%| -.r) `p.r ~)
  =/  want=(list flaw)
    :~  %count  %pass  %dat  %kelvin  %name  %xtr  %nym  %event-id  %author  %edited  %link  %no-event  %root-text  %root-id  %text  %ugn  %cry  %fief  %order  %op
    ==
  ;:  weld
    (expect-eq !>(`(list flaw)`~) !>((skip want |=(f=flaw (~(has in got) f)))))
    (expect-eq !>(20) !>(~(wyt in got)))
  ==
++  test-teeth-walk
  ::  every scenario: a different expectation, the other test mode's result where it
  ::  matters, and for a proof each field
  %-  all-false
  %-  zing
  %+  turn  vec-walk
  |=  v=walk-vec
  ^-  (list [@t ?])
  =/  n  |=(t=@t (rap 3 ~[nam.v ' ' t]))
  ?:  ?=(%| -.exp.v)
    :~  [(n 'tag') (chk-walk v(exp [%| ?:(?=(%count p.exp.v) %op %count)]))]
        [(n 'need') (chk-walk v(exp [%& %| 1]))]
    ==
  ?:  ?=(%| -.p.exp.v)
    :~  [(n 'id') (chk-walk v(exp [%& %| +(p.p.exp.v)]))]
        [(n 'flaw') (chk-walk v(exp [%| %count]))]
    ==
  =/  p=proof  p.p.exp.v
  =/  w  |=(q=proof (chk-walk v(exp [%& %& q])))
  :~  [(n 'who') (w p(who +(who.p)))]
      [(n 'pas') (w p(pas (mix 1 pas.p)))]
      [(n 'nym') (w p(nym (cat 3 nym.p 's')))]
      [(n 'rift') (w p(rift.point +(rift.point.p)))]
      [(n 'life') (w p(life.point +(life.point.p)))]
      [(n 'keys') (w p(keys.point ~))]
      [(n 'sponsor') (w p(sponsor.point ?~(sponsor.point.p `~zod ~)))]
      [(n 'fief') (w p(fief.point ?~(fief.point.p `[%if .1.2.3.4 1] ~)))]
      [(n 'author') (w p(author +(author.p)))]
      [(n 'handle') (w p(handle (cat 3 handle.p 'x')))]
      [(n 'name') (w p(name (cat 3 name.p 'x')))]
      [(n 'root') (w p(root +(root.p)))]
      [(n 'tip') (w p(tip +(tip.p)))]
      [(n 'chain') (w p(chain [1 chain.p]))]
      [(n 'replies') (w p(replies +(replies.p)))]
      [(n 'until') (w p(until +(until.p)))]
      [(n 'flaw') (chk-walk v(exp [%| %count]))]
  ==
++  test-teeth-walk-inputs
  ::  corrupt the INPUT of every scenario that ends in a proof: the walk must notice
  %-  all-false
  %-  zing
  %+  turn  vec-walk
  |=  v=walk-vec
  ^-  (list [@t ?])
  ?.  ?=([%& %& *] exp.v)  ~
  ?~  pos.v  ~
  =/  n  |=(t=@t (rap 3 ~[nam.v ' ' t]))
  =/  tip=post  i.pos.v
  :~  [(n 'tip-edited') (chk-walk v(pos [tip(edited &) t.pos.v]))]
      [(n 'tip-author') (chk-walk v(pos [tip(author +(author.tip)) t.pos.v]))]
      [(n 'tip-id') (chk-walk v(pos [tip(id +(id.tip)) t.pos.v]))]
      [(n 'tip-text') (chk-walk v(pos [tip(text (cat 3 text.tip ' x')) t.pos.v]))]
      [(n 'tip-replies') (chk-walk v(pos [tip(replies +(replies.tip)) t.pos.v]))]
      [(n 'drop-root') (chk-walk v(pos (snip `(list post)`pos.v)))]
      [(n 'no-nym') =(exp.v (walk cla.v pos.v |=(@p ~) test.v))]
  ==
++  test-walk-proof-invariants
  ::  SPEC 6.4 on every proof the scenarios yield
  %-  none
  %+  murn  vec-walk
  |=  v=walk-vec
  ^-  (unit [@t ?])
  =/  r  (walk cla.v pos.v nym-of test.v)
  ?.  ?=([%& %& *] r)  ~
  =/  p=proof  p.p.r
  :+  ~  nam.v
  ?&  =(1 ~(wyt by keys.point.p))
      =(`[2 pas.p] (~(get by keys.point.p) life.point.p))
      =(life.point.p (lent chain.p))
      (lte rift.point.p life.point.p)
      =(?=(^ fief.point.p) ?=(^ sponsor.point.p))
      |(?=(~ sponsor.point.p) =(`who.p sponsor.point.p))
      ?=(?(~ [~ %if *]) fief.point.p)
      =(`nym.p (nym-of who.p))
      (star-ok who.p)
      =(`tip.p (bind (split-pass pas.p) |=([@ @ @ xtr=@] xtr)))
      =(`[1 root.p] (biff (split-pass pas.p) |=([@ @ dat=@ @] (parse-dat dat))))
      ?~(cla.v & =(u.cla.v [who.p pas.p]))
  ==
++  test-walk-prefixes
  ::  the caller feeds the walk one post at a time: every proper prefix of a
  ::  complete valid chain asks for exactly the next post's id
  %-  none
  %-  zing
  %+  turn  vec-walk
  |=  v=walk-vec
  ^-  (list [@t ?])
  ?.  ?=([%& %& *] exp.v)  ~
  =/  n=@ud  1
  |-  ^-  (list [@t ?])
  ?:  (gte n (lent pos.v))  ~
  :_  $(n +(n))
  :-  (rap 3 ~[nam.v ' prefix ' (scot %ud n)])
  =([%& %| id:(snag n pos.v)] (walk cla.v (scag n pos.v) nym-of test.v))
::  --- +check-claim alone, on every scenario that has a claim (~ = the claim is good)
++  vec-claim
  ^-  (list [nam=@t cla=claim exp=(unit flaw)])
  :~  ['life1-step1-need-root' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['life1-claim-ok' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['life3-claim-ok' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['truncated-claim-walk-ok-but-unsettled' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['edited-spawn' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['wrong-nym' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['rekey-first' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['spawn-twice' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['root-no-groundwire' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['root-is-a-reply-needs-more' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['extra-token' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['tco-in-place-of-nym' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['non-ascii' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['mention-prefix-ok' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['space-separated-ok' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['cry-mismatch' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.8063.6a86.06e7.a297.c0c4.8744.06d8.080e.af3a.4755.bd87.8535.0a76.8858.630c.b70f.a37b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['foreign-kelvin' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0x6f05.b59d.3b20.01bf.782d.ace9.d900.001d.8127.8e1c.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] [~ %kelvin]]
      ['claim-tip-not-fetched-first' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['claim-wrong-root' [~diglec-minned-taghul-binfyn--fandem-bilsed-patwyt-rictel 0xde0.b6b3.a764.0037.ef05.b59d.3b1f.f90f.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['ugn-changed-midchain' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['link-broken' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['proof-replies-from-tip' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['no-posts-claim' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['count-before-claim-flaw' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0x5] [~ %pass]]
      ['32-events-ok' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0010.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['32-events-need-root' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0010.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['33-events' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0010.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['33-events-no-root-yet' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0010.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['claim-bad-pass' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0x5] [~ %pass]]
      ['claim-bad-dat' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xb3.78b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] [~ %dat]]
      ['claim-name-wrong' [~nacmev-hopsyn-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] [~ %name]]
      ['claim-name-galaxy-sponsor' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-dozper 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] [~ %name]]
      ['claim-xtr-equals-root' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0000.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] [~ %xtr]]
      ['claim-xtr-zero' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0x6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] [~ %xtr]]
      ['claim-xtr-2^63' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0x4000.0000.0000.0000.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] [~ %xtr]]
      ['claim-flaw-before-event-id' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0000.6f05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] [~ %xtr]]
      ['claim-parent-below-root' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['claim-root-id' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['claim-tip-is-root' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0000.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['event-text-emptied-by-fetch' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['root-capitalised-ok' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['root-upper-ok' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['root-padded-ok' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['root-gm-groundwire' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['root-gm-Groundwire' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['root-groundwire-bang' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['root-hashtag' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['root-groundwired' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['root-groundwire-twice' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['root-groundwire-then-word' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['root-mention-groundwire' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['spawn-single-newline-ok' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
      ['spawn-crlf-blank-lines-ok' [~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163] ~]
  ==
++  chk-claim
  |=  [nam=@t cla=claim exp=(unit flaw)]
  ^-  ?
  =/  r  (check-claim cla nym-of)
  ?-  -.r
    %|  =(exp `p.r)
    %&  &(?=(~ exp) =(`[ugn.p.r cry.p.r dat.p.r tip.p.r] (split-pass pas.cla)) =(`nym.p.r (nym-of who.cla)))
  ==
++  test-check-claim
  (none (turn vec-claim |=(v=[nam=@t cla=claim exp=(unit flaw)] [nam.v (chk-claim v)])))
++  test-teeth-check-claim
  %-  all-false
  %+  turn  vec-claim
  |=  v=[nam=@t cla=claim exp=(unit flaw)]
  [nam.v (chk-claim v(exp ?~(exp.v `%pass ?:(?=(%pass u.exp.v) `%dat `%pass))))]
++  id-who   `@p`0xdb33.1657.ab35.02f7.e741.51e5.98c3.a7f2
++  id-nym   `@t`'.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
++  id-pas1  `@`0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
++  id-pas3  `@`0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163
++  test-check-claim-identity
  =/  k1=known  [0x7b0e.22f9.24bf.d30e.a08c.f36a.4e26.74d4.53fe.be19.6ae3.604b.a2d8.1a5d.9f33.9931 0xb571.3a86.8851.bf2a.c702.a089.254c.a801.14dc.dfd6.5b3d.3531.396e.a5fd.1230.ab6a 0x1bc.16d6.74ec.8000.0ec0.de38 2.000.000.000.000.000.000 2.000.000.000.000.000.111 id-nym]
  %-  none
  :~  ['nym' =(`id-nym (nym-of id-who))]
      ['life1' =([%& k1] (check-claim [id-who id-pas1] nym-of))]
      ['life3' =([%& k1(cry 0x9c7e.19ee.3aab.76c9.f011.5737.05c8.4b50.73e8.3d69.f7a7.b399.a880.acd3.1d75.b230, tip 2.000.000.000.000.000.333)] (check-claim [id-who id-pas3] nym-of))]
      ['nym-gate-fails' =([%| %nym] (check-claim [id-who id-pas1] |=(@p ~)))]
      ['other-who' =([%| %name] (check-claim [`@p`+(id-who) id-pas1] nym-of))]
      ['not-a-comet' =([%| %name] (check-claim [~sampel-palnet id-pas1] nym-of))]
      ['pass-0' =([%| %pass] (check-claim [id-who 0] nym-of))]
      ::  the order of A4: a bad pass wins over a bad name
      ['order' =([%| %pass] (check-claim [~zod 0] nym-of))]
  ==
::  --- vectors.json `identity.point_life1` / `point_life3` (SPEC 6.4)
++  point-of
  |=  n=@t
  ^-  (unit point)
  =/  l  (skim vec-walk |=(v=walk-vec =(n nam.v)))
  ?~  l  ~
  =/  r  (walk cla.i.l pos.i.l nym-of test.i.l)
  ?.  ?=([%& %& *] r)  ~
  `point.p.p.r
++  test-points
  =/  p1=point  [0 1 (my [1 [2 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) ~ ~]
  =/  p3=point  [1 3 (my [3 [2 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.ab76.c9f0.1157.3705.c84b.5073.e83d.69f7.a7b3.99a8.80ac.d31d.75b2.307b.0e22.f924.bfd3.0ea0.8cf3.6a4e.2674.d453.febe.196a.e360.4ba2.d81a.5d9f.3399.3163]] ~) [~ ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud] [~ %if .203.0.113.7 31.337]]
  ;:  weld
    (expect-eq !>(`p1) !>((point-of 'life1-claim-ok')))
    (expect-eq !>(`p1) !>((point-of 'life1-manual-ok')))
    (expect-eq !>(`p3) !>((point-of 'life3-claim-ok')))
    (expect-eq !>(`p3) !>((point-of 'life3-manual-ok')))
    (expect-eq !>(`@`id-pas1) !>(pass:(~(got by keys.p1) 1)))
    (expect-eq !>(`@`id-pas3) !>(pass:(~(got by keys.p3) 3)))
  ==
::  --- fixtures end to end: bytes -> +read-body -> +walk
++  fix-chain
  ^-  (list [want=@ud body=octs])
  :~  [2.000.000.000.000.000.333 [870 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,204],"entities":{},"id_str":"2000000000000000333","text":"%breach\\n\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n\\n2RHuiDo9rT6yDHtVvsTxe969VDe65Dhlu7tEjy7DTOu4CSkBYC72SrFrra8wsU1cvs3WcmOgl4vO8ajbDLJIARkpheC6EuXp","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000333"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000222","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']]
      [2.000.000.000.000.000.222 [869 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,203],"entities":{},"id_str":"2000000000000000222","text":"%rekey\\n\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n\\n2RHuiDo9qaOSVJs6avo1aW6NUw4YXaCyyKxDrjI9JTYpYgUkCDdeTpzjLZXPbdGfvWxlp2YNYEESqeF5JDFz8wdo5Mi4imG1","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000222"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":1,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000111","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']]
      [2.000.000.000.000.000.111 [861 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,195],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":1,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']]
      [2.000.000.000.000.000.000 [556 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,10],"entities":{},"id_str":"2000000000000000000","text":"groundwire","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000000"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":1,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false}']]
  ==
++  fix-spawn  `[want=@ud body=octs]`[2.000.000.000.000.000.111 [861 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,195],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']]
++  fix-foreign  `[want=@ud body=octs]`[2.000.000.000.000.000.444 [867 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,195],"entities":{},"id_str":"2000000000000000444","text":"%spawn\\n\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"43","name":"Mallory","screen_name":"mallory","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000444"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"43","in_reply_to_screen_name":"mallory"}']]
++  fix-edited  `[want=@ud body=octs]`[2.000.000.000.000.000.111 [881 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,195],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111","2000000000000000112"],"editable_until_msecs":"1796036723000","edits_remaining":"4","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":true,"isStaleEdit":true,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']]
++  fix-posts
  |=  l=(list [want=@ud body=octs])
  ^-  (list post)
  %+  murn  l
  |=  [want=@ud body=octs]
  =/  r  (read-body want 200 `body)
  ?:(?=(%post -.r) `post.r ~)
+$  res  (each (each proof @ud) flaw)
++  exp-of
  |=  n=@t
  ^-  (unit res)
  =/  l  (skim vec-walk |=(v=walk-vec =(n nam.v)))
  ?~(l ~ `exp.i.l)
++  test-fixture-chain
  =/  all   (fix-posts fix-chain)
  =/  root  (slag 3 all)
  =/  l1    (fix-posts ~[fix-spawn])
  ;:  weld
    (expect-eq !>(4) !>((lent all)))
    ::  add-by-URL of the life-3 tip, and the same with the claim
    (expect-eq !>((exp-of 'life3-manual-ok')) !>(`(unit res)``(walk ~ all nym-of |)))
    (expect-eq !>((exp-of 'life3-claim-ok')) !>(`(unit res)``(walk `[id-who id-pas3] all nym-of |)))
    ::  one post at a time
    (expect-eq !>([%& %| 2.000.000.000.000.000.222]) !>((walk ~ (scag 1 all) nym-of |)))
    (expect-eq !>([%& %| 2.000.000.000.000.000.111]) !>((walk ~ (scag 2 all) nym-of |)))
    (expect-eq !>([%& %| 2.000.000.000.000.000.000]) !>((walk ~ (scag 3 all) nym-of |)))
    ::  life 1 from the settled spawn fixture
    (expect-eq !>((exp-of 'life1-claim-ok')) !>(`(unit res)``(walk `[id-who id-pas1] (weld l1 root) nym-of |)))
    (expect-eq !>((exp-of 'life1-manual-ok')) !>(`(unit res)``(walk ~ (weld l1 root) nym-of |)))
    ::  the old life-1 pass against the life-3 chain, and the reverse
    (expect-eq !>([%| %event-id]) !>((walk `[id-who id-pas1] all nym-of |)))
    (expect-eq !>([%| %event-id]) !>((walk `[id-who id-pas3] (weld l1 root) nym-of |)))
    ::  another account's copy of the spawn text; an edited spawn
    (expect-eq !>([%| %author]) !>((walk ~ (weld (fix-posts ~[fix-foreign]) root) nym-of |)))
    (expect-eq !>([%| %edited]) !>((walk ~ (weld (fix-posts ~[fix-edited]) root) nym-of |)))
  ==
--
