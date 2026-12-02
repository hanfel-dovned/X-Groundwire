::  tests/lib/x-post.hoon: the X endpoint, response classification, text grammar
::
::    GENERATED from vectors/vectors.json and vectors/fixtures/*.json -- do not edit by hand.
::    every vector value is embedded below; nothing is read at test time.
::    each +test-* arm yields the NAMES of the vectors that failed; the
::    +test-teeth-* arms corrupt a vector and require the check to fail.
::
/-  *x
/+  *test, *x-codec, *x-post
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
::  --- constants
++  test-constants
  %-  none
  :~  ['max-text' =(2.048 max-text)]
      ['max-body' =(65.536 max-body)]
      ['canary-id' =(20 canary-id)]
      ['ua' =('groundwire-x/1' ua)]
      ['real-base' =('https://cdn.syndication.twimg.com' real-base)]
  ==
++  test-url
  %-  none
  :~  ['real' =('https://cdn.syndication.twimg.com/tweet-result?id=20&token=a' (url '' 20))]
      ['no-dots' =('https://cdn.syndication.twimg.com/tweet-result?id=2000000000000000111&token=a' (url '' 2.000.000.000.000.000.111))]
      ['mock' =('http://127.0.0.1:8787/tweet-result?id=9223372036854775807&token=a' (url 'http://127.0.0.1:8787' max-id))]
  ==
::  --- text grammar
++  vec-tokens
  ^-  (list [txt=@t exp=(unit (list @t))])
  :~  ['a b' [~ ~['a' 'b']]]
      [' a\0a\0ab\09c\0d\0a' [~ ~['a' 'b' 'c']]]
      ['@bob a b c' [~ ~['a' 'b' 'c']]]
      ['@bob @carol x' [~ ~['x']]]
      ['a @bob' [~ ~['a' '@bob']]]
      ['@waytoolonghandle_x a' [~ ~['@waytoolonghandle_x' 'a']]]
      ['caf\c3\a9 a' ~]
      ['a\e2\80\8bb' ~]
      ['' [~ ~]]
      ['@bob' [~ ~]]
  ==
++  test-tokens
  (none (turn vec-tokens |=(v=[txt=@t exp=(unit (list @t))] [txt.v =(exp.v (tokens txt.v))])))
++  test-teeth-tokens
  %-  all-false
  %+  turn  vec-tokens
  |=  v=[txt=@t exp=(unit (list @t))]
  [txt.v =(?~(exp.v `~ `['x' u.exp.v]) (tokens txt.v))]
++  test-tokens-edges
  %-  none
  :~  ['2048-bytes' =(`~[(fil 3 2.048 'a')] (tokens (fil 3 2.048 'a')))]
      ['2049-bytes' =(~ (tokens (fil 3 2.049 'a')))]
      ['2049-spaces' =(~ (tokens (fil 3 2.049 ' ')))]
      ['del' =(~ (tokens 'a\7fb'))]
      ['vt' =(~ (tokens 'a\0bb'))]
      ['nul-inside' =(~ (tokens (can 3 ~[[1 'a'] [1 0] [1 'b']])))]
      ['mention-16' =(`~['a'] (tokens '@abcdefghijklmno a'))]
      ['mention-17' =(`~['@abcdefghijklmnop' 'a'] (tokens '@abcdefghijklmnop a'))]
      ['bare-at' =(`~['@' 'a'] (tokens '@ a'))]
      ['mention-dot' =(`~['@a.b' 'c'] (tokens '@a.b c'))]
      ['is-mention' &((is-mention '@a_B9') !(is-mention 'a') !(is-mention '@') !(is-mention '@a-b'))]
      ['is-nym' &((is-nym '.a') (is-nym '.a.b') !(is-nym '.') !(is-nym 'a.b') !(is-nym '.A') !(is-nym '.a1'))]
      ['nym-160' (is-nym (cat 3 '.' (fil 3 159 'a')))]
      ['nym-161' !(is-nym (cat 3 '.' (fil 3 160 'a')))]
  ==
++  vec-gw
  ^-  (list [txt=@t exp=?])
  :~  ['groundwire' &]
      ['GROUNDWIRE!' &]
      ['#GroundWire' &]
      ['ground wire' |]
      ['gr\d0\beundwire' |]
      ['https://t.co/abc' |]
      ['groundwired' &]
  ==
++  test-has-groundwire
  (none (turn vec-gw |=(v=[txt=@t exp=?] [txt.v =(exp.v (has-groundwire txt.v))])))
++  test-teeth-has-groundwire
  (all-false (turn vec-gw |=(v=[txt=@t exp=?] [txt.v =(!exp.v (has-groundwire txt.v))])))
++  test-has-groundwire-edges
  %-  none
  :~  ['at-2048' (has-groundwire (cat 3 (fil 3 2.038 ' ') 'groundwire'))]
      ['over-2048' !(has-groundwire (cat 3 (fil 3 2.039 ' ') 'groundwire'))]
      ['empty' !(has-groundwire '')]
  ==
++  vec-event
  ^-  (list [txt=@t =op nym=@t dat=@t d=data])
  :~  :*  '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG'
          %spawn  '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
          '2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG'
          [0x7b0e.22f9.24bf.d30e.a08c.f36a.4e26.74d4.53fe.be19.6ae3.604b.a2d8.1a5d.9f33.9931 0xb571.3a86.8851.bf2a.c702.a089.254c.a801.14dc.dfd6.5b3d.3531.396e.a5fd.1230.ab6a ~]
      ==
      :*  '%rekey\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2RHuiDo9qaOSVJs6avo1aW6NUw4YXaCyyKxDrjI9JTYpYgUkCDdeTpzjLZXPbdGfvWxlp2YNYEESqeF5JDFz8wdo5Mi4imG1'
          %rekey  '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
          '2RHuiDo9qaOSVJs6avo1aW6NUw4YXaCyyKxDrjI9JTYpYgUkCDdeTpzjLZXPbdGfvWxlp2YNYEESqeF5JDFz8wdo5Mi4imG1'
          [0x7b0e.22f9.24bf.d30e.a08c.f36a.4e26.74d4.53fe.be19.6ae3.604b.a2d8.1a5d.9f33.9931 0x636a.8606.e7a2.97c0.c487.4406.d808.0eaf.3a47.55bd.8785.350a.7688.5863.0cb7.0fa3 [~ .203.0.113.7 31.337]]
      ==
      :*  '%breach\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2RHuiDo9rT6yDHtVvsTxe969VDe65Dhlu7tEjy7DTOu4CSkBYC72SrFrra8wsU1cvs3WcmOgl4vO8ajbDLJIARkpheC6EuXp'
          %breach  '.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine'
          '2RHuiDo9rT6yDHtVvsTxe969VDe65Dhlu7tEjy7DTOu4CSkBYC72SrFrra8wsU1cvs3WcmOgl4vO8ajbDLJIARkpheC6EuXp'
          [0x7b0e.22f9.24bf.d30e.a08c.f36a.4e26.74d4.53fe.be19.6ae3.604b.a2d8.1a5d.9f33.9931 0x9c7e.19ee.3aab.76c9.f011.5737.05c8.4b50.73e8.3d69.f7a7.b399.a880.acd3.1d75.b230 [~ .203.0.113.7 31.337]]
      ==
  ==
++  chk-event
  |=  [txt=@t =op nym=@t dat=@t d=data]
  ^-  ?
  ?&  =(txt (event-text op nym dat))
      =(`[op nym d] (parse-event txt))
      =(dat (en-data d))
  ==
++  test-event
  (none (turn vec-event |=(v=[txt=@t =op nym=@t dat=@t d=data] [`@t`op.v (chk-event v)])))
++  test-teeth-event
  %-  all-false
  %-  zing
  %+  turn  vec-event
  |=  v=[txt=@t =op nym=@t dat=@t d=data]
  :~  [(cat 3 'op ' op.v) (chk-event v(op ?:(=(%rekey op.v) %spawn %rekey)))]
      [(cat 3 'nym ' op.v) (chk-event v(nym (cat 3 nym.v 's')))]
      [(cat 3 'cry ' op.v) (chk-event v(cry.d (mix 1 cry.d.v)))]
      [(cat 3 'txt ' op.v) (chk-event v(txt (cat 3 txt.v ' ')))]
  ==
++  test-event-lengths
  ::  SPEC 3.3: 193 characters for the test identity's %spawn
  (expect-eq !>(193) !>((met 3 txt:(snag 0 vec-event))))
++  test-event-refused
  =/  e    (snag 0 vec-event)
  =/  bad  |=(t=@t =(~ (parse-event t)))
  %-  none
  :~  ['good' !(bad txt.e)]
      ['spaces-ok' !(bad (rap 3 ~['%spawn ' nym.e '  ' dat.e ' ']))]
      ['mention-ok' !(bad (rap 3 ~['@alice @bob ' txt.e]))]
      ['empty' (bad '')]
      ['two-tokens' (bad (rap 3 ~['%spawn ' nym.e]))]
      ['four-tokens' (bad (rap 3 ~[txt.e ' x']))]
      ['op-no-cen' (bad (rap 3 ~['spawn ' nym.e ' ' dat.e]))]
      ['op-case' (bad (rap 3 ~['%Spawn ' nym.e ' ' dat.e]))]
      ['op-unknown' (bad (rap 3 ~['%fief ' nym.e ' ' dat.e]))]
      ['nym-no-dot' (bad (rap 3 ~['%spawn ' (rsh [3 1] nym.e) ' ' dat.e]))]
      ['nym-upper' (bad (rap 3 ~['%spawn .Resides ' dat.e]))]
      ['data-short' (bad (rap 3 ~['%spawn ' nym.e ' ' (rsh [3 1] dat.e)]))]
      ['amp' (bad (rap 3 ~[txt.e ' &amp;']))]
      ['link' (bad (rap 3 ~[txt.e ' https://t.co/abc']))]
      ['mention-after' (bad (rap 3 ~[txt.e ' @bob']))]
      ['non-ascii' (bad (rap 3 ~[txt.e ' \c3\a9']))]
  ==
::  --- response classification (vectors.json `fetch`; body ~ = the response had no body)
+$  fetch-vec  [nam=@t want=@ud sas=@ud body=(unit octs) exp=fetched]
++  vec-fetch
  ^-  (list fetch-vec)
  :~  :*  'tweet'  2.000.000.000.000.000.111  200
          [~ 857 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'tombstone'  2.000.000.000.000.000.111  200
          [~ 142 '{"__typename":"TweetTombstone","tombstone":{"text":{"entities":[],"rtl":false,"text":"This post was deleted by the post author. Learn more"}}}']
          [%gone %tombstone]
      ==
      :*  'empty-tombstone'  2.000.000.000.000.000.111  200
          [~ 46 '{"__typename":"TweetTombstone","tombstone":{}}']
          [%gone %tombstone]
      ==
      :*  '404-html'  2.000.000.000.000.000.111  404
          [~ 16 '<html>dog</html>']
          [%gone %not-found]
      ==
      :*  'empty-object'  2.000.000.000.000.000.111  200
          [~ 2 '{}']
          [%junk %empty-object]
      ==
      :*  '429'  2.000.000.000.000.000.111  429
          [~ 0 '']
          [%retry %status-429]
      ==
      :*  '500-html'  2.000.000.000.000.000.111  500
          [~ 25 '<html>Fastly error</html>']
          [%retry %status-5xx]
      ==
      :*  '400'  2.000.000.000.000.000.111  400
          [~ 24 '{"error":"Bad request."}']
          [%retry %status]
      ==
      :*  '301'  2.000.000.000.000.000.111  301
          [~ 0 '']
          [%retry %status]
      ==
      :*  'not-json'  2.000.000.000.000.000.111  200
          [~ 6 '<html>']
          [%junk %not-json]
      ==
      :*  'array'  2.000.000.000.000.000.111  200
          [~ 2 '[]']
          [%junk %not-object]
      ==
      :*  'empty-body'  2.000.000.000.000.000.111  200
          [~ 0 '']
          [%junk %empty-body]
      ==
      :*  'too-large'  2.000.000.000.000.000.111  200
          [~ 65.537 (fil 3 65.537 'a')]
          [%junk %too-large]
      ==
      :*  'wrong-id'  2.000.000.000.000.000.222  200
          [~ 857 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %wrong-id]
      ==
      :*  'id-leading-zero'  2.000.000.000.000.000.111  200
          [~ 858 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"02000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %id]
      ==
      :*  'id-2^63'  9.223.372.036.854.775.808  200
          [~ 857 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"9223372036854775808","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %id]
      ==
      :*  'other-typename'  2.000.000.000.000.000.111  200
          [~ 868 '{"__typename":"TweetUnavailable","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %typename]
      ==
      :*  'no-user'  2.000.000.000.000.000.111  200
          [~ 724 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %user-id]
      ==
      :*  'text-number'  2.000.000.000.000.000.111  200
          [~ 661 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":5,"user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %text]
      ==
      :*  'parent-null-is-toplevel'  2.000.000.000.000.000.111  200
          [~ 840 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":null,"in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' ~ | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'parent-garbage'  2.000.000.000.000.000.111  200
          [~ 841 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"12x","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %parent]
      ==
      :*  'no-isEdited'  2.000.000.000.000.000.111  200
          [~ 840 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %edit-fields]
      ==
      :*  'no-edit-control'  2.000.000.000.000.000.111  200
          [~ 714 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %edit-fields]
      ==
      :*  'no-conversation-count'  2.000.000.000.000.000.111  200
          [~ 834 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %replies]
      ==
      :*  'conversation-count-string'  2.000.000.000.000.000.111  200
          [~ 859 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":"0","news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %replies]
      ==
      :*  'conversation-count-float'  2.000.000.000.000.000.111  200
          [~ 859 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0.5,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %replies]
      ==
      :*  'conversation-count-negative-zero'  2.000.000.000.000.000.111  200
          [~ 858 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":-0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %replies]
      ==
      :*  'edited-is-a-post'  2.000.000.000.000.000.111  200
          [~ 877 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111","2000000000000000112"],"editable_until_msecs":"1796036723000","edits_remaining":"4","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":true,"isStaleEdit":true,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] & 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'no-editable-until-ok'  2.000.000.000.000.000.111  200
          [~ 772 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"]},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 0 '2026-11-30T10:05:23.000Z']]
      ==
      :*  '504-no-body-is-transport'  2.000.000.000.000.000.111  504
          ~
          [%retry %transport]
      ==
      :*  '504-empty-body-is-transport'  2.000.000.000.000.000.111  504
          [~ 0 '']
          [%retry %transport]
      ==
      :*  '504-with-body'  2.000.000.000.000.000.111  504
          [~ 42 '<html>Fastly error: gateway timeout</html>']
          [%retry %status-5xx]
      ==
      :*  '500-no-body'  2.000.000.000.000.000.111  500
          ~
          [%retry %status-5xx]
      ==
      :*  '200-no-body'  2.000.000.000.000.000.111  200
          ~
          [%junk %empty-body]
      ==
      :*  'text-2048-kept'  2.000.000.000.000.000.111  200
          [~ 2.710 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'text-2049-is-empty-post'  2.000.000.000.000.000.111  200
          [~ 2.711 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'text-emoji-over-limit-is-empty-post'  2.000.000.000.000.000.111  200
          [~ 9.902 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66\\ud83d\\udc68\\u200d\\ud83d\\udc69\\u200d\\ud83d\\udc67\\u200d\\ud83d\\udc66","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'text-null'  2.000.000.000.000.000.111  200
          [~ 664 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":null,"user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %text]
      ==
      :*  'no-text'  2.000.000.000.000.000.111  200
          [~ 652 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %text]
      ==
      :*  'nul-escape-at-end-of-text'  2.000.000.000.000.000.111  200
          [~ 863 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG\\u0000","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %not-json]
      ==
      :*  'nul-escape-in-id'  2.000.000.000.000.000.111  200
          [~ 863 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111\\u0000","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %not-json]
      ==
      :*  'nul-escape-in-unused-field'  2.000.000.000.000.000.111  200
          [~ 863 '{"__typename":"Tweet","lang":"e\\u0000n","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %not-json]
      ==
      :*  'nul-raw-byte'  2.000.000.000.000.000.111  200
          [~ 858 '{"__typename":"Tweet","lang":"e\00n","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %not-json]
      ==
      :*  'nan'  2.000.000.000.000.000.111  200
          [~ 859 '{"__typename":"Tweet","lang":"en","favorite_count":NaN,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %not-json]
      ==
      :*  'infinity'  2.000.000.000.000.000.111  200
          [~ 865 '{"__typename":"Tweet","lang":"en","favorite_count":-Infinity,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %not-json]
      ==
      :*  'lone-surrogate-in-name'  2.000.000.000.000.000.111  200
          [~ 858 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"\\ud800","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %not-json]
      ==
      :*  'lone-surrogate-in-unused-field'  2.000.000.000.000.000.111  200
          [~ 861 '{"__typename":"Tweet","lang":"\\udc00","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %not-json]
      ==
      :*  'surrogate-pair-in-name-ok'  2.000.000.000.000.000.111  200
          [~ 864 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"\\ud83d\\ude00","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' '\f0\9f\98\80' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'until-13-digits'  2.000.000.000.000.000.111  200
          [~ 857 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"9999999999999","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 9.999.999.999.999 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'until-14-digits-is-0'  2.000.000.000.000.000.111  200
          [~ 858 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"10000000000000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 0 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'until-leading-zero-is-0'  2.000.000.000.000.000.111  200
          [~ 848 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"0123","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 0 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'until-zero'  2.000.000.000.000.000.111  200
          [~ 845 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"0","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 0 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'until-nondigit-is-0'  2.000.000.000.000.000.111  200
          [~ 847 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"12x","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 0 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'until-number-is-0'  2.000.000.000.000.000.111  200
          [~ 855 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":1796036723000,"edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 0 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'handle-65-is-empty'  2.000.000.000.000.000.111  200
          [~ 917 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 '' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'name-257-is-empty'  2.000.000.000.000.000.111  200
          [~ 1.109 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' '' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'created-33-is-empty'  2.000.000.000.000.000.111  200
          [~ 866 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '']]
      ==
      :*  'typename-33'  2.000.000.000.000.000.111  200
          [~ 885 '{"__typename":"TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %no-typename]
      ==
      :*  'user-id-zero'  2.000.000.000.000.000.111  200
          [~ 856 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"0","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %user-id]
      ==
      :*  'user-id-2^63'  2.000.000.000.000.000.111  200
          [~ 874 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"9223372036854775808","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %user-id]
      ==
      :*  'isEdited-only'  2.000.000.000.000.000.111  200
          [~ 856 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":true,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] & 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'edit-ids-other'  2.000.000.000.000.000.111  200
          [~ 857 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000110"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] & 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'edit-ids-empty'  2.000.000.000.000.000.111  200
          [~ 836 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":[],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] & 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'conversation-count-10-digits'  2.000.000.000.000.000.111  200
          [~ 866 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":9999999999,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 9.999.999.999 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'conversation-count-11-digits'  2.000.000.000.000.000.111  200
          [~ 867 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":10000000000,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%junk %replies]
      ==
      :*  'duplicate-key-last-wins'  2.000.000.000.000.000.111  200
          [~ 880 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"conversation_count":7,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 7 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'trailing-garbage'  2.000.000.000.000.000.111  200
          [~ 858 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}x']
          [%junk %not-json]
      ==
      :*  '204'  2.000.000.000.000.000.111  204
          [~ 0 '']
          [%retry %status]
      ==
      :*  '403'  2.000.000.000.000.000.111  403
          [~ 0 '']
          [%retry %status]
      ==
      :*  '599'  2.000.000.000.000.000.111  599
          [~ 1 'x']
          [%retry %status-5xx]
      ==
      :*  '600'  2.000.000.000.000.000.111  600
          [~ 1 'x']
          [%retry %status]
      ==
      :*  '404-with-tweet-body'  2.000.000.000.000.000.111  404
          [~ 857 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%gone %not-found]
      ==
      :*  'tombstone-with-tweet-fields'  2.000.000.000.000.000.111  200
          [~ 866 '{"__typename":"TweetTombstone","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%gone %tombstone]
      ==
  ==
++  chk-fetch
  |=  v=fetch-vec
  ^-  ?
  =(exp.v (read-body want.v sas.v body.v))
++  test-fetch
  (none (turn vec-fetch |=(v=fetch-vec [nam.v (chk-fetch v)])))
++  test-fetch-count
  (expect-eq !>(73) !>((lent vec-fetch)))
++  test-fetch-body-lengths
  ::  the generator's byte counts are the real ones (no vector here has a trailing NUL)
  %-  none
  %+  turn  vec-fetch
  |=  v=fetch-vec
  [nam.v ?~(body.v & =(p.u.body.v (met 3 q.u.body.v)))]
++  test-teeth-fetch
  ::  every vector: a different expectation fails; every %post: each field is compared
  %-  all-false
  %-  zing
  %+  turn  vec-fetch
  |=  v=fetch-vec
  ^-  (list [@t ?])
  =/  n  |=(t=@t (rap 3 ~[nam.v ' ' t]))
  ?.  ?=(%post -.exp.v)
    :~  [(n 'tag') (chk-fetch v(exp [%junk %teeth]))]
        [(n 'class') (chk-fetch v(exp ?:(?=(%junk -.exp.v) [%retry why.exp.v] [%junk why.exp.v])))]
    ==
  =/  p  post.exp.v
  :~  [(n 'id') (chk-fetch v(exp [%post p(id +(id.p))]))]
      [(n 'author') (chk-fetch v(exp [%post p(author +(author.p))]))]
      [(n 'handle') (chk-fetch v(exp [%post p(handle (cat 3 handle.p 'x'))]))]
      [(n 'name') (chk-fetch v(exp [%post p(name (cat 3 name.p 'x'))]))]
      [(n 'text') (chk-fetch v(exp [%post p(text (cat 3 text.p 'x'))]))]
      [(n 'parent') (chk-fetch v(exp [%post p(parent ?~(parent.p `1 ~))]))]
      [(n 'edited') (chk-fetch v(exp [%post p(edited !edited.p)]))]
      [(n 'replies') (chk-fetch v(exp [%post p(replies +(replies.p))]))]
      [(n 'until') (chk-fetch v(exp [%post p(until +(until.p))]))]
      [(n 'created') (chk-fetch v(exp [%post p(created (cat 3 created.p 'x'))]))]
      [(n 'want') (chk-fetch v(want +(want.v)))]
      [(n 'status') (chk-fetch v(sas 500))]
  ==
++  test-fetch-tags
  ::  the vectors produce every tag of CONTRACT 3.3
  =/  got=(set [@tas @tas])
    %-  silt
    %+  turn  vec-fetch
    |=  v=fetch-vec
    =/  r  (read-body want.v sas.v body.v)
    ?:(?=(%post -.r) [%post %post] [-.r why.r])
  =/  want=(list [@tas @tas])
    :~  [%post %post]  [%gone %not-found]  [%gone %tombstone]
        [%retry %transport]  [%retry %status-429]  [%retry %status-5xx]  [%retry %status]
        [%junk %empty-body]  [%junk %too-large]  [%junk %not-json]  [%junk %not-object]
        [%junk %empty-object]  [%junk %no-typename]  [%junk %typename]  [%junk %id]
        [%junk %wrong-id]  [%junk %user-id]  [%junk %text]  [%junk %parent]
        [%junk %edit-fields]  [%junk %replies]
    ==
  ;:  weld
    (expect-eq !>(`(list [@tas @tas])`~) !>((skip want |=(t=[@tas @tas] (~(has in got) t)))))
    (expect-eq !>((lent want)) !>(~(wyt in got)))
  ==
++  test-read-body-edges
  ::  not in vectors.json: octs whose length and atom disagree, and status precedence
  %-  none
  :~  ['nul-padded' =([%junk %not-json] (read-body 5 200 `[3 '{}']))]
      ['length-short' =([%junk %not-json] (read-body 5 200 `[1 '{}']))]
      ['all-nul' =([%junk %not-json] (read-body 5 200 `[4 0]))]
      ['exactly-max' =([%junk %not-json] (read-body 5 200 `[65.536 (fil 3 65.536 'a')]))]
      ['404-first' =([%gone %not-found] (read-body 5 404 ~))]
      ['504-big-len-zero-atom' =([%retry %status-5xx] (read-body 5 504 `[1 0]))]
      ['status-0' =([%retry %status] (read-body 5 0 ~))]
      ['status-201' =([%retry %status] (read-body 5 201 `[2 '{}']))]
      ['never-retry-from-post-of' =([%junk %not-object] (post-of 5 [%a ~]))]
      ['post-of-null' =([%junk %not-object] (post-of 5 ~))]
  ==
++  test-read-response
  ::  the transport half (vectors.json `fetch` entry with status null, and SPEC 5.2)
  %-  none
  :~  ['progress' =(~ (read-response 5 [%progress [200 ~] 0 ~ ~]))]
      ['progress-with-bytes' =(~ (read-response 5 [%progress [200 ~] 10 `20 `[2 '{}']]))]
      ['cancel' =(`[%retry %transport] (read-response 5 [%cancel ~]))]
      ['504-no-file' =(`[%retry %transport] (read-response 5 [%finished [504 ~] ~]))]
      ['504-file' =(`[%retry %status-5xx] (read-response 5 [%finished [504 ~] `['text/html' [2 'no']]]))]
      ['404' =(`[%gone %not-found] (read-response 5 [%finished [404 ~] ~]))]
      ['200-no-file' =(`[%junk %empty-body] (read-response 5 [%finished [200 ~] ~]))]
      ['200-empty-object' =(`[%junk %empty-object] (read-response 5 [%finished [200 ~] `['application/json' [2 '{}']]]))]
      :-  'finished-is-read-body'
      %+  levy  vec-fetch
      |=  v=fetch-vec
      .=  `exp.v
      %+  read-response  want.v
      [%finished [sas.v ~] ?~(body.v ~ `['application/json' u.body.v])]
  ==
::  --- the mock X posts (vectors/fixtures/*.json, byte for byte; expectations from the Python twin)
++  vec-fixture
  ^-  (list [nam=@t want=@ud body=octs exp=fetched])
  :~  :*  'breach'  2.000.000.000.000.000.333
          [866 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,202],"entities":{},"id_str":"2000000000000000333","text":"%breach\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2RHuiDo9rT6yDHtVvsTxe969VDe65Dhlu7tEjy7DTOu4CSkBYC72SrFrra8wsU1cvs3WcmOgl4vO8ajbDLJIARkpheC6EuXp","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000333"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000222","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.333 42 'alice' 'Alice' '%breach\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2RHuiDo9rT6yDHtVvsTxe969VDe65Dhlu7tEjy7DTOu4CSkBYC72SrFrra8wsU1cvs3WcmOgl4vO8ajbDLJIARkpheC6EuXp' [~ 2.000.000.000.000.000.222] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'canary'  20
          [538 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,24],"entities":{},"id_str":"20","text":"just setting up my twttr","user":{"id_str":"12","name":"jack","screen_name":"jack","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["20"],"editable_until_msecs":"1142976014000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":19264,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false}']
          [%post [20 12 'jack' 'jack' 'just setting up my twttr' ~ | 19.264 1.142.976.014.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'edited'  2.000.000.000.000.000.111
          [877 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111","2000000000000000112"],"editable_until_msecs":"1796036723000","edits_remaining":"4","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":true,"isStaleEdit":true,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] & 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'foreign'  2.000.000.000.000.000.444
          [863 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000444","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"43","name":"Mallory","screen_name":"mallory","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000444"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"43","in_reply_to_screen_name":"mallory"}']
          [%post [2.000.000.000.000.000.444 43 'mallory' 'Mallory' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'rekey'  2.000.000.000.000.000.222
          [865 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,201],"entities":{},"id_str":"2000000000000000222","text":"%rekey\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2RHuiDo9qaOSVJs6avo1aW6NUw4YXaCyyKxDrjI9JTYpYgUkCDdeTpzjLZXPbdGfvWxlp2YNYEESqeF5JDFz8wdo5Mi4imG1","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000222"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":1,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000111","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.222 42 'alice' 'Alice' '%rekey\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2RHuiDo9qaOSVJs6avo1aW6NUw4YXaCyyKxDrjI9JTYpYgUkCDdeTpzjLZXPbdGfvWxlp2YNYEESqeF5JDFz8wdo5Mi4imG1' [~ 2.000.000.000.000.000.111] | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'root'  2.000.000.000.000.000.000
          [559 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,13],"entities":{},"id_str":"2000000000000000000","text":"gm Groundwire","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000000"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":1,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false}']
          [%post [2.000.000.000.000.000.000 42 'alice' 'Alice' 'gm Groundwire' ~ | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'spawn-replied'  2.000.000.000.000.000.111
          [857 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":1,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 1 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'spawn'  2.000.000.000.000.000.111
          [857 '{"__typename":"Tweet","lang":"en","favorite_count":0,"created_at":"2026-11-30T10:05:23.000Z","display_text_range":[0,193],"entities":{},"id_str":"2000000000000000111","text":"%spawn\\n.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\\n2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG","user":{"id_str":"42","name":"Alice","screen_name":"alice","is_blue_verified":false,"profile_image_shape":"Circle","verified":false},"edit_control":{"edit_tweet_ids":["2000000000000000111"],"editable_until_msecs":"1796036723000","edits_remaining":"5","is_edit_eligible":true},"conversation_count":0,"news_action_type":"conversation","isEdited":false,"isStaleEdit":false,"in_reply_to_status_id_str":"2000000000000000000","in_reply_to_user_id_str":"42","in_reply_to_screen_name":"alice"}']
          [%post [2.000.000.000.000.000.111 42 'alice' 'Alice' '%spawn\0a.resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine\0a2nwZ9af9EjnncZP8EcLbdEEQSZcwBgI1vBVM8Wp71Tg8dApouKSJWl3fsgGIovgojdZ44pzx0qTYuXWrbgJsp7AG' [~ 2.000.000.000.000.000.000] | 0 1.796.036.723.000 '2026-11-30T10:05:23.000Z']]
      ==
      :*  'tombstone'  5
          [142 '{"__typename":"TweetTombstone","tombstone":{"text":{"entities":[],"rtl":false,"text":"This post was deleted by the post author. Learn more"}}}']
          [%gone %tombstone]
      ==
  ==
++  test-fixtures
  %-  none
  %+  turn  vec-fixture
  |=  v=[nam=@t want=@ud body=octs exp=fetched]
  [nam.v &(=(exp.v (read-body want.v 200 `body.v)) =(p.body.v (met 3 q.body.v)))]
++  test-teeth-fixtures
  %-  all-false
  %+  turn  vec-fixture
  |=  v=[nam=@t want=@ud body=octs exp=fetched]
  :-  nam.v
  ?:  ?=(%post -.exp.v)
    =(exp.v (read-body +(want.v) 200 `body.v))
  =(exp.v (read-body want.v 404 `body.v))
++  test-fixture-facts
  ::  CONTRACT 6.1, stated independently of the generated expectations
  =/  f
    |=  n=@t
    ^-  fetched
    =/  l  (skim vec-fixture |=(v=[nam=@t want=@ud body=octs exp=fetched] =(n nam.v)))
    ?~  l  [%junk %no-such-fixture]
    (read-body want.i.l 200 `body.i.l)
  =/  po  |=(n=@t =/(r (f n) ?>(?=(%post -.r) post.r)))
  %-  none
  :~  ['root' =([2.000.000.000.000.000.000 42 ~ | 1] [id author parent edited replies]:(po 'root'))]
      ['root-text' =('gm Groundwire' text:(po 'root'))]
      ['root-groundwire' (has-groundwire text:(po 'root'))]
      ['spawn' =([2.000.000.000.000.000.111 42 `2.000.000.000.000.000.000 | 0] [id author parent edited replies]:(po 'spawn'))]
      ['spawn-event' ?=([~ %spawn *] (parse-event text:(po 'spawn')))]
      ['spawn-replied' =((po 'spawn-replied') =+((po 'spawn') -(replies 1)))]
      ['rekey' =([2.000.000.000.000.000.222 42 `2.000.000.000.000.000.111 | 1] [id author parent edited replies]:(po 'rekey'))]
      ['rekey-event' =(``[.203.0.113.7 31.337] (bind (parse-event text:(po 'rekey')) |=(e=event fief.data.e)))]
      ['breach' =([2.000.000.000.000.000.333 42 `2.000.000.000.000.000.222 | 0] [id author parent edited replies]:(po 'breach'))]
      ['breach-event' ?=([~ %breach *] (parse-event text:(po 'breach')))]
      ['tombstone' =([%gone %tombstone] (f 'tombstone'))]
      ['foreign' =([2.000.000.000.000.000.444 43 `2.000.000.000.000.000.000] [id author parent]:(po 'foreign'))]
      ['foreign-text' =(text:(po 'spawn') text:(po 'foreign'))]
      ['edited' =([2.000.000.000.000.000.111 &] [id edited]:(po 'edited'))]
      ['canary' =([20 12 ~ |] [id author parent edited]:(po 'canary'))]
  ==
--
