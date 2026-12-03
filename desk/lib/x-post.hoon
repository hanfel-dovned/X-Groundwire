::  lib/x-post.hoon: the X endpoint, response classification, text grammar.  pure, total.
::
/-  *x
/+  *x-codec
|%
++  real-base  'https://cdn.syndication.twimg.com'
++  ua         'groundwire-x/1'
++  max-body   65.536
++  max-text   2.048
++  canary-id  20
++  url
  |=  [base=@t id=@ud]
  ^-  @t
  (rap 3 ~[?:(=('' base) real-base base) '/tweet-result?id=' (crip (a-co:co id)) '&token=a'])
++  get
  |=  [jon=json key=@t]
  ^-  (unit json)
  ?.  ?=([%o *] jon)  ~
  (~(get by p.jon) key)
++  str
  |=  [jon=json key=@t max=@ud]
  ^-  (unit @t)
  ?~  v=(get jon key)  ~
  ?.  ?=([%s *] u.v)  ~
  ?:  (gth (met 3 p.u.v) max)  ~
  `p.u.v
::  +num: a JSON number that is a plain non-negative integer of at most 10 digits
::
++  num
  |=  [jon=json key=@t]
  ^-  (unit @ud)
  ?~  v=(get jon key)  ~
  ?.  ?=([%n *] u.v)  ~
  (dec-of p.u.v 10)
++  dec-of
  |=  [t=@t max=@ud]
  ^-  (unit @ud)
  =/  n  (met 3 t)
  ?:  |(=(0 n) (gth n max))  ~
  ?:  &((gth n 1) =('0' (end 3 t)))  ~
  =/  i=@ud  0
  =/  acc=@ud  0
  |-  ^-  (unit @ud)
  ?:  =(i n)  `acc
  =/  c  (cut 3 [i 1] t)
  ?.  &((gte c '0') (lte c '9'))  ~
  $(i +(i), acc (add (mul 10 acc) (sub c '0')))
::  +post-of: total decoder for one tweet-result body
::
++  post-of
  |=  [want=@ud jon=json]
  ^-  fetched
  ?.  ?=([%o *] jon)  [%junk %not-object]
  ?:  =(~ p.jon)  [%junk %empty-object]
  ?~  typ=(str jon '__typename' 32)  [%junk %no-typename]
  ?:  =('TweetTombstone' u.typ)  [%gone %tombstone]
  ?.  =('Tweet' u.typ)  [%junk %typename]
  ?~  ids=(str jon 'id_str' 19)  [%junk %id]
  ?~  id=(parse-id u.ids)  [%junk %id]
  ?.  =(want u.id)  [%junk %wrong-id]
  =/  usr=json  (fall (get jon 'user') ~)
  ?~  uis=(str usr 'id_str' 19)  [%junk %user-id]
  ?~  uid=(parse-id u.uis)  [%junk %user-id]
  ::  a text over max-text is a post no grammar matches (''), never %junk:
  ::  the claimant chooses the post, so its content must not look like an endpoint fault
  ::
  =/  tex  (get jon 'text')
  ?.  ?=([~ %s *] tex)  [%junk %text]
  =/  txt=@t  ?:((gth (met 3 p.u.tex) max-text) '' p.u.tex)
  =/  par=(unit json)  (get jon 'in_reply_to_status_id_str')
  =/  parent=(unit (unit @ud))
    ?~  par  `~
    ?:  ?=(~ u.par)  `~
    ?.  ?=([%s *] u.par)  ~
    ?~  p=(parse-id p.u.par)  ~
    ``u.p
  ?~  parent  [%junk %parent]
  =/  ie   (get jon 'isEdited')
  =/  ise  (get jon 'isStaleEdit')
  =/  ec=json  (fall (get jon 'edit_control') ~)
  =/  eid  (get ec 'edit_tweet_ids')
  ?.  ?&  ?=([~ %b *] ie)
          ?=([~ %b *] ise)
          ?=([~ %a *] eid)
          (levy p.u.eid |=(j=json ?=([%s *] j)))
      ==
    [%junk %edit-fields]
  =/  edited=?
    ?|  p.u.ie
        p.u.ise
        !=(p.u.eid ~[[%s u.ids]])
    ==
  ::  the reply count is information only (SPEC 5.2): a missing or odd one is 0
  ::
  =/  rep=@ud  (fall (num jon 'conversation_count') 0)
  =/  until=@ud
    ?~  u=(str ec 'editable_until_msecs' 13)  0
    (fall (dec-of u.u 13) 0)
  :-  %post
  :*  u.id  u.uid
      (fall (str usr 'screen_name' 64) '')
      (fall (str usr 'name' 256) '')
      txt  u.parent  edited  rep  until
      (fall (str jon 'created_at' 32) '')
  ==
::  +read-body: status + body -> fetched (the part shared with the Python twin)
::
++  read-body
  |=  [want=@ud sas=@ud body=(unit octs)]
  ^-  fetched
  ?:  =(404 sas)  [%gone %not-found]
  ::  the runtime reports DNS, connect, TLS and socket failures as a 504 with no body
  ::
  ?:  &(=(504 sas) |(?=(~ body) =(0 p.u.body)))  [%retry %transport]
  ?:  =(429 sas)  [%retry %status-429]
  ?:  &((gte sas 500) (lte sas 599))  [%retry %status-5xx]
  ?.  =(200 sas)  [%retry %status]
  ?~  body  [%junk %empty-body]
  ?:  =(0 p.u.body)  [%junk %empty-body]
  ?:  (gth p.u.body max-body)  [%junk %too-large]
  ?.  =(p.u.body (met 3 q.u.body))  [%junk %not-json]
  ::  a cord cannot hold a trailing NUL: refuse the escape anywhere in the body
  ::
  ?^  (find "\\u0000" (trip q.u.body))  [%junk %not-json]
  ?~  jon=(de:json:html q.u.body)  [%junk %not-json]
  (post-of want u.jon)
::  +read-response: ~ for %progress (not an answer: the request is still open)
::
++  read-response
  |=  [want=@ud res=client-response:iris]
  ^-  (unit fetched)
  ?-    -.res
      %progress  ~
      %cancel    `[%retry %transport]
      %finished
    :-  ~
    %^  read-body  want  status-code.response-header.res
    ?~(full-file.res ~ `data.u.full-file.res)
  ==
::  +tokens: split on SP LF CR TAB; any other byte outside 0x21-0x7e refuses the text;
::  leading @mention tokens are dropped
::
++  tokens
  |=  txt=@t
  ^-  (unit (list @t))
  =/  n  (met 3 txt)
  ?:  (gth n max-text)  ~
  =|  [out=(list @t) cur=(list @)]
  =/  i=@ud  0
  |-  ^-  (unit (list @t))
  =/  fin  ?~(cur out [(rep 3 (flop cur)) out])
  ?:  =(i n)
    =/  res=(list @t)  (flop fin)
    |-  ^-  (unit (list @t))
    ?~  res  `~
    ?.  (is-mention i.res)  `res
    $(res t.res)
  =/  c  (cut 3 [i 1] txt)
  ?:  |(=(c 32) =(c 10) =(c 13) =(c 9))  $(i +(i), out fin, cur ~)
  ?.  &((gth c 32) (lth c 127))  ~
  $(i +(i), cur [c cur])
++  is-mention
  |=  t=@t
  ^-  ?
  =/  n  (met 3 t)
  ?.  &(=('@' (end 3 t)) (gte n 2) (lte n 16))  |
  %+  levy  (slag 1 (rip 3 t))
  |=  c=@
  ?|  &((gte c 'a') (lte c 'z'))
      &((gte c 'A') (lte c 'Z'))
      &((gte c '0') (lte c '9'))
      =(c '_')
  ==
++  is-nym
  |=  t=@t
  ^-  ?
  =/  n  (met 3 t)
  ?.  &(=('.' (end 3 t)) (gte n 2) (lte n 160))  |
  (levy (rip 3 t) |=(c=@ |(=(c '.') &((gte c 'a') (lte c 'z')))))
++  parse-event
  |=  txt=@t
  ^-  (unit event)
  ?~  tok=(tokens txt)  ~
  ?.  ?=([@ @ @ ~] u.tok)  ~
  =/  o=(unit op)
    ?:  =('%spawn' i.u.tok)   `%spawn
    ?:  =('%rekey' i.u.tok)   `%rekey
    ?:  =('%breach' i.u.tok)  `%breach
    ~
  ?~  o  ~
  ?.  (is-nym i.t.u.tok)  ~
  ?~  d=(de-data i.t.t.u.tok)  ~
  `[u.o i.t.u.tok u.d]
::  what tooling emits: one blank line between the three lines, no trailing
::  newline.  +parse-event splits on whitespace runs, so the single-newline
::  form parses to the same event.
::
++  event-text
  |=  [=op nym=@t dat=@t]
  ^-  @t
  (rap 3 ~['%' op 10 10 nym 10 10 dat])
::  SPEC 3.1: the root text IS the one word `groundwire`: strip leading and
::  trailing SP, LF, CR, TAB (the tokenizer's whitespace set), then compare
::  with A-Z lowercased.  (The name is historical: it no longer means
::  "contains".)
::
++  has-groundwire
  |=  txt=@t
  ^-  ?
  ?:  (gth (met 3 txt) max-text)  |
  =/  strip
    |=  a=tape
    ^-  tape
    ?~  a  ~
    ?:  |(=(i.a 32) =(i.a 10) =(i.a 13) =(i.a 9))  $(a t.a)
    a
  =("groundwire" (cass (flop (strip (flop (strip (trip txt)))))))
--
