# %x — Groundwire comets backed by a thread on X.com — SPEC v1

Status: normative for %x **kelvin 1**. Target: the Groundwire RELEASE kernel (zuse 408; urbit `origin/gw/release`
d59b63d). PR #71/#72 are not assumed. Companion files: `CONTRACT.md` (what to build), `vectors.json` (shared test
vectors, reproduced in both Python and Hoon), `fixtures/*.json` (mock X posts), `ref/` (reference code that produced
and cross-checked the vectors under `urbit eval`). Appendix B lists what a second round of
verification changed; Appendix C lists the review points that were not adopted, and why; Appendix E records the
decision that removed the "settled tip" rule and added the fork rule (7.1).

Words: MUST / MUST NOT / SHOULD are normative. "Silence" means: no fact is given to Jael, the failure is recorded
locally. Every number in this document is a v1 constant.

---------------------------------------------------------------------------------------------------
## 1. Model in one page

- A comet's name commits two things only: its signing key `ugn` and the id of one X post, the **root**.
  `name = shaf %cfig tweak(ugn, dat)` (suite C as on release), `dat = (can 0 ~[(mat %x) (mat 1) (mat root-id)])`.
- Everything else — the encryption key `cry`, life, rift, fief — is stated by the **thread**: a chain of replies by
  the root's author, each a direct reply to the one before. Event 1 is `%spawn`; later events are `%rekey` or `%breach`.
- The comet carries the id of its newest event post (the **tip**) in `xtr`. A verifier fetches the tip by id, then
  each parent, until it reaches the root; it rebuilds the pass from what it fetched and requires it to be
  bit-identical to the pass Ames forwarded.
- Anyone on X can reply to any post, so the thread is never expected to be free of other replies: a reply by
  another account is never a candidate, and no reply count decides anything. If the AUTHOR posted two valid event
  replies to the same post (a **fork**), the EARLIER one - the lower post id - is the canonical child (7.1).
- The agent `%x` on desk `%x` is the Jael domain verifier for domain `%x`. It gives Jael positive verdicts and,
  rarely, stale notices. It never gives a negative verdict and never gives chain udiffs.
- Trust root: X, its CDN and the web PKI. Nothing on X is signed. Two credentials exist: the ring (signing seed) and
  the X account. A packet-path verification needs both; an operator's add-by-URL needs only the X account (section 9).

---------------------------------------------------------------------------------------------------
## 2. Identity

### 2.1 dat
`dat = (can 0 ~[(mat %x) (mat 1) (mat root-id)])`, `root-id` in `1 .. 2^63-1` (X ids are signed 64-bit; an id of 2^63
or more can never be fetched). `(mat %x)` is 13 bits, `0x1e38`. Example: root 1234567890123456789 gives
`0x112210f47de98115ec0de38`.

Parsing (`parse-dat`) MUST be total and MUST NOT call `rub` or `cue`:
1. `(met 0 dat) <= 104`.
2. Three `mat` items read with the bounded reader `mat-at` (length-of-length at most 8 zero bits; value-bit caps 8,
   8 and 63): domain, kelvin, id. (`mat-at` on a lone 1 bit — the `mat` of 0 — returns width 1, value 0.)
3. domain `== %x`; no bits after the third item; id `!= 0`; `dat == make-dat(kelvin, id)` (canonical).
4. The result is `[kelvin id]`. A kelvin other than 1 is not ours: silence.

### 2.2 pass and xtr
`pass = (can 0 ~[[8 'c'] [256 ugn] [256 cry] (mat dat) [(met 0 xtr) xtr]])`, with **`xtr` = the tip post id** as a plain
atom, `root-id < xtr <= 2^63-1`. One id, not a list: the walk back uses each post's own parent id, so a list would be
redundant and would need its own canonical form. A valid kelvin-1 pass is at most 86 bytes.

`split-pass` MUST be total and MUST NOT call `com:nu:cric`, `rub` or `cue` (a 33-bit zero run at bit 520 bails
`%fail` straight through `mole`): first byte `'c'`; `520 < (met 0 pass) <= 704` (88 bytes); `mat-at` at bit 520 with
value cap 104; `pass == make-pass(ugn, cry, dat, xtr)`.

### 2.3 name
`fig(ugn, dat)`: `ugn` MUST pass `on-curve` **before** `scap` is called — the `%scap` jet returns different garbage
on every call for a non-point. `on-curve(ugn)` is true iff ALL of:
1. `ugn < 2^256`;
2. its low 255 bits (the y coordinate) are `< 2^255 - 19` — canonical. (The jet reduces y mod p silently; %x does not.)
3. `(mole |.((point-add:ed ugn ugn)))` is not `~` (it decodes);
4. `8·ugn` — three doublings with `point-add:ed` — is not the identity, whose encoding is the atom `1`. A small-order
   key gives a name whose tweaked secret scalar is the public `mit`: anyone could sign for it.

A strict RFC 8032 decoder followed by the small-order test gives the same answers (`vectors.json` `on_curve`, 18
cases with the `fig` result of each). Then
`mit = (shax (can 3 ~[[32 ugn] [(met 3 dat) dat]]))`, `who = (shaf %cfig (scap:ed ugn mit))`.
A name is acceptable (`star-ok`) only if it is a comet and its low 16 bits are `>= 256` (a comet whose numeric sponsor
is a galaxy is dropped by Ames at `sift-open-packet`).

### 2.4 mnemonym
`nym(who)` is the gw-btc mnemonym of the 128-bit @p (`de:ship` of `lib/mnemonyms`, tweaked form: one leading dot,
up to 12 lowercase words joined by dots). The verifier only ever ENCODES a @p and compares strings.

---------------------------------------------------------------------------------------------------
## 3. Thread grammar

### 3.1 Root post
The post whose id is in `dat`. It MUST be a top-level post (no `in_reply_to_status_id_str`), never edited (5.3), and
its own `text` MUST BE the single word `groundwire`: remove every leading and every trailing SP (0x20), LF (0x0a),
CR (0x0d) and TAB (0x09) byte (the whitespace set of 3.3), lowercase the bytes `A`-`Z`, and the result MUST equal the
ten bytes `groundwire`. So `Groundwire` (a phone's auto-capital) and a stray trailing newline pass; `gm groundwire`,
`groundwire!`, `#groundwire`, `groundwired` and any text with a second word, a link or a mention fail. Only `text`
counts (never a quoted post, a card or `entities`). Text over 2,048 bytes (measured before stripping) does not match
(the fetch layer hands such a text on as the empty string, 5.2).

### 3.2 Event posts
Event `i` (`i >= 1`) is a post by the SAME numeric author (`user.id_str` of each post as fetched by its own id) whose
`in_reply_to_status_id_str` is the id of event `i-1` (event 0 = the root), never edited, with a strictly greater id
than its parent. Posts by other authors are not candidates at all. At most **32** events per chain (so at most 31 key
changes in an identity's life).

A post may have any number of other replies, by anyone, the author included: they are never fetched and never
matter. "First reply" is NOT a validity rule (it cannot be proven by id: a reader by id cannot list the replies of
a post). Any same-author reply chain that satisfies this section is a VALID chain. When a verifier is shown two
valid chains of one comet, the fork rule of 7.1 says which one it follows.

### 3.3 Event text
Tokenization of `text` (exact):
1. More than 2,048 bytes: invalid (after the fetch layer it is the empty string: zero tokens, invalid).
2. Split on runs of SP (0x20), LF (0x0a), CR (0x0d), TAB (0x09). Any other byte outside `0x21..0x7e` makes the whole
   text invalid (so does any non-ASCII character).
3. Drop leading tokens that match `@[A-Za-z0-9_]{1,15}` (hidden reply-mention prefixes).
4. Exactly three tokens MUST remain: `<op> <nym> <data>`.

- `<op>` is exactly `%spawn`, `%rekey` or `%breach`. Event 1 MUST be `%spawn`; no later event may be.
- `<nym>` starts with `.`, is 2..160 bytes of `[a-z.]`, and MUST equal `nym(who)` byte for byte, in every event.
- `<data>` is section 3.4.
- No HTML unescaping, no use of `entities`, no t.co restoration. An `&`, a link or attached media adds or changes a
  token and makes the post invalid.

Tooling writes, and users are told to post, the three tokens on three lines with ONE BLANK LINE between them:
`<op> LF LF <nym> LF LF <data>`, no trailing newline (195 characters for the test identity; the longest possible is
7 + 2 + 156 + 2 + 96 = 263 for `%breach`, within X's 280). The layout is a recommendation, not a rule: step 2 splits
on whitespace RUNS, so `<op> LF <nym> LF <data>` (what earlier tooling wrote), CRLF line ends and single spaces all
give the same three tokens and the same event.

`life` = number of events. `rift` = number of `%breach` events. `cry` and fief are those of the LAST event: every
event restates the full current state, and an event without a fief removes it from the thread's state. (A
verifier whose Jael already holds a fief for the comet cannot withdraw it on the release: 6.4.)

### 3.4 `<data>`
Byte layout (byte 0 first):

| bytes | field |
|---|---|
| 0 | flags: bit 0 = fief present. Bits 1-7 MUST be 0 (bit 1 is reserved for a sponsor, not in v1) |
| 1..32 | `ugn`, the 32-byte signing public key as in the pass |
| 33..64 | `cry`, the 32-byte encryption public key as in the pass |
| 65..68 | only if fief: IPv4 address as the Hoon `@if` atom, low byte first (1.2.3.4 = `0x01020304` → bytes `04 03 02 01`) |
| 69..70 | only if fief: UDP port, low byte first |

`N` = 65 bytes without a fief, 71 with. Let `A` be the little-endian atom of those `N` bytes (so flags are the low
byte: `A = flags | ugn<<8 | cry<<264 | ip<<520 | port<<552`).

**base62**: alphabet `0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz` (digit values 0..61 in that
order), most significant digit first, **fixed length**: exactly **88** characters when `N = 65`, exactly **96** when
`N = 71`, left-padded with `0`.

- Encode: repeat `L` times: prepend `alphabet[A mod 62]`, `A = A div 62`. (`A < 2^(8N) < 62^L`, so nothing is left.)
- Decode: (1) length MUST be 88 or 96; (2) every character in the alphabet; (3) `A = sum(digit * 62^k)`;
  (4) `A < 2^520` for 88, `A < 2^568` for 96; (5) low byte of `A` MUST be 0 for 88, 1 for 96; (6) fields by position;
  (7) re-encoding the fields MUST give the same string.

Fief sanity, checked on the tip event only: port `1..65535`; first octet not 0, not `>= 224`, and not 127 unless the
agent is in test mode (section 12). Private ranges are allowed. `ugn` MUST be identical in every event.

The data string omits `dat` on purpose: `dat` is rebuilt from the id of the root that was actually fetched, so the
same data string under another root yields a different comet and a nym that no longer matches.

---------------------------------------------------------------------------------------------------
## 4. Where things live

| item | where |
|---|---|
| root id | `dat` (in the name) |
| `ugn` | pass; restated in every event's data |
| `cry`, fief | pass (`cry`); the tip event's data |
| tip id | `xtr` (in the pass, outside the name) |
| life, rift | the thread only (the forwarded writ carries neither) |

The miner runs before the `%spawn` reply exists. Tooling order: root post → mine → `%spawn` reply → `finalize` bakes
`xtr` into the ring and builds the feed → boot. The feed's life MUST equal the event count and its rift the `%breach`
count, or the ship's packets are silently undecryptable.

### 4.1 Seeds, ring and feed (tooling; the verifier never sees them)
- A seed is a 32-byte atom. `ugn = pub:(luck:ed sgn-seed)` and `cry = pub:(luck:ed cry-seed)` (`luck:ed`: SHA-512 of
  the seed's 32 little-endian bytes, clamped as in RFC 8032; the public key is the 32-byte point encoding as an atom).
- `ring = (can 0 ~[[8 'C'] [256 sgn-seed] [256 cry-seed] (mat dat) [(met 0 xtr) xtr]])` — the pass layout with the
  seeds in place of the keys and `'C'` in place of `'c'`. `pub:ex:(nol:nu:cric ring)` MUST equal the pass.
- Before the `%spawn` reply exists the ring has no `xtr` (the name does not depend on it); `finalize` rewrites the
  ring with `xtr` = the reply's id. A `%breach` replaces `cry-seed` and `xtr`; `sgn-seed` never changes.
- `feed = (scot %uw (jam [[%2 ~] who rift [[life ring] ~]]))`, `life` = number of events, `rift` = number of
  `%breach` events.
- The test identity's seeds are `(shax 'label')` — the SHA-256 digest of the ASCII label, digest bytes read
  little-endian (`vectors.json` `identity.note`).

---------------------------------------------------------------------------------------------------
## 5. Fetching

### 5.1 Request
`GET https://cdn.syndication.twimg.com/tweet-result?id=<decimal id>&token=a`, headers
`user-agent: groundwire-x/1`, `accept: application/json`; redirects 0, retries 0; own 30 s Behn deadline per attempt;
the URL is built from an atom, never from text. The endpoint is X's embed backend: undocumented, no SLA.

### 5.2 Classification (total; every response is exactly one class)

| class | when | meaning |
|---|---|---|
| `%post` | 200, JSON object, `__typename == "Tweet"`, `id_str` is canonical decimal and EQUALS the requested id, all relied-on fields well-typed, body `<= 65,536` bytes | usable |
| `%gone` | 404 (`%not-found`); 200 with `__typename == "TweetTombstone"` (`%tombstone`) | not available now. NOT proof of deletion: a live public post can tombstone |
| `%junk` | any other 200: `{}`, not JSON, not an object, other `__typename`, missing or mistyped field, wrong `id_str`, empty or oversized body | never evidence; ends the job. It does NOT count toward the breaker by itself (5.4) |
| `%retry` | 429 (`%status-429`), 5xx (`%status-5xx`), any other status incl. 3xx/400/401/403 (`%status`); Iris `%cancel`, our deadline, and a **504 with no body** (`%transport`) | never evidence; same id is retried, 3 attempts in all |

- The runtime reports DNS, connect, TLS and socket failures as a `%finished` response with status 504 and no body;
  Iris also turns any zero-length body into "no body". So 504 with an absent or empty body is `[%retry %transport]`;
  a 504 that carries a body came from X's edge and is `%status-5xx`.
- Iris `%progress` is NOT an answer (the request is still open): it is ignored; the Behn deadline covers a stall.
- Status is examined first: 404, then 504-without-body, 429, 5xx, any other non-200. Then, for a 200, in this order:
  no or empty body (`%empty-body`); over 65,536 bytes (`%too-large`); **the body contains a byte 0x00, or the six
  bytes `\u0000` anywhere** (`%not-json`: a Hoon cord cannot hold a trailing NUL, so an escaped NUL would make two
  implementations read different strings); not parseable as JSON (`%not-json`: `NaN`, `Infinity`, a lone surrogate
  escape anywhere, trailing garbage are all not JSON); then the fields in the order of the `%junk` tags in
  `CONTRACT.md` 3.3 — the first failing check names the result. A duplicate key: the last one wins.

Relied-on fields (a missing or mistyped one is `%junk`): `__typename` (string, at most 32 bytes); `id_str`;
`user.id_str` (a canonical id like any other); `text` (a string); `in_reply_to_status_id_str` (absent or null =
top-level; else a canonical id); `isEdited` and `isStaleEdit` (booleans); `edit_control.edit_tweet_ids` (array of
strings).
Ids are 1..19 digits, no leading zero, value `1..2^63-1`.

**A `text` longer than 2,048 bytes is a `%post` whose text is the empty string** — never `%junk`. The claimant
chooses which post a verifier fetches (a legal post of 140 emoji sequences is about 3.5 KB), so the CONTENT of a
post must never look like an endpoint fault. The empty text then fails the walk (`%text` or `%root-text`).

Optional fields, display or scheduling only; a missing, mistyped or over-long value is the default, never `%junk`:
`edit_control.editable_until_msecs` (a string of 1..13 digits with no leading zero, or `"0"`; anything else is 0),
`user.screen_name` (at most 64 bytes, else empty), `user.name` (256), `created_at` (32), and
`conversation_count` (a JSON number that is a plain non-negative integer of at most 10 digits; anything else is 0).
**The reply count is information only**: it is stored and shown, and NO rule reads it (Appendix E).

### 5.3 Edits
A post is **unedited** iff `isEdited == false` and `isStaleEdit == false` and `edit_tweet_ids == [id_str]`. An edited
post is a `%post` with `edited = true`; a chain containing one is invalid (`%edited`). Content at an id never changes,
so a verifier does not wait for the edit window before a positive verdict; it re-checks each chain once after the
latest `editable_until_msecs` in it (section 8). That value only ever brings a re-check EARLIER.

### 5.4 Limits
- At most 4 jobs run at once, each with ONE fetch in flight; at most 2 of the 4 may be packet-sourced.
- Token bucket for all fetches: capacity 60, refill 1 per whole second elapsed (the remainder under a second is
  carried, not dropped). Every fetch spends 1 token; with none, the job ends (`%busy`).
- **Packet floor**: a packet-sourced job may START only when the bucket holds 21 or more tokens; otherwise it is
  dropped (`%busy`, no negative-cache entry; the peer retransmits). The floor is tested at the start only: a running
  job is never killed for it, so a flood of free names cannot make an honest chain die half-way.
- Queue: 64 waiting jobs, of which at most 32 packet-sourced. Writs beyond that are dropped silently.
- **Canary**: post id 20. One fetch of it, one attempt, inside the same job, is made when a job that is NOT
  packet-sourced is about to end with (a) `%gone` on a pinned verified chain (section 8), (b) any `%junk`, or
  (c) three failed attempts of which the last was a status-`%retry`. The canary tells "X is broken" from "this post
  is odd".
- **Circuit breaker**: counts consecutive canary fetches that X answered with anything but a `%post` (`%junk`,
  `%gone`, status-`%retry`). Any `%post`, canary or not, resets the count; a `%transport` result does not count and
  does not reset. At 5 the breaker opens for 1 hour: no fetches, no verdicts, **no stale notices**, UI banner
  "X endpoint changed or blocked". Nothing a packet-sourced job fetches can raise the count (the sender picks that
  post), and a ship that is merely offline never opens the breaker.

---------------------------------------------------------------------------------------------------
## 6. Verification algorithm

Inputs: either a **claim** `[who pass]` (from a `%jael-writ`, a recheck, a refresh, or our own pass) or a bare
**tip id** (operator add-by-URL). Every job has a **source**: `%packet` (every `%jael-writ`, with no exception),
`%manual` (operator add or recheck), `%refresh` (the schedule), `%own` (our own chain).
All steps are in `lib/x-verify` (`check-claim`, `walk`, `relate`) and `lib/x-core` (`admit`, `settle`).
Outcomes: POSITIVE (a `%verdict` fact with a point), NO-OP, SILENCE (+ local record), STALE (`%stale-notice`).
There is no negative outcome.

### 6.1 Before any fetch (`admit`)
| # | check | on failure |
|---|---|---|
| A1 | breaker closed | SILENCE `%halted` |
| A2 | claim: `who` is a comet (`%not-comet`); `who != our` unless this is the own-ship job (`%ours`). Bare tip: `1 <= tip <= 2^63-1` (`%bad-id`) | SILENCE |
| A3 | claim: `who` not on the local blocklist | SILENCE `%blocked` |
| A4 | claim (`check-claim`), in this order: `split-pass` ok (`%pass`); `parse-dat` ok (`%dat`); kelvin 1 (`%kelvin`); `star-ok(who)` and `fig(ugn, dat) == who` (`%name`); `root-id < xtr <= 2^63-1` (`%xtr`); `nym(who)` computable (`%nym`) | SILENCE, no cold entry for A2-A4 on a packet (junk names are free) |
| A5 | no job or queue entry for the same ship (or the same bare tip) | SILENCE `%in-flight` |
| A6 | packet only: no unexpired negative-cache (`cold`) entry for `who` **with this same tip** | SILENCE `%cold`. A claim with a different tip is admitted: a replayed old attestation must not block the current one |
| A7 | packet only: the claimed tip is not an earlier event of the chain we hold for `who` | SILENCE `%old`, no fetch (replayed old attestation) |
| A8 | packet only: NOT (we hold `who` as verified with this exact pass AND Jael's `/lyfe/who` equals its life) | NO-OP `%known`: no fetch; mark the identity attested. (Defensive: release Ames does not forward an attestation in that state, section 7) |
| A9 | queue not full: 64 waiting, at most 32 of them packet-sourced | SILENCE `%queue-full` |

### 6.2 The walk (one fetch at a time, tip first)
Fetch the tip. After every `%post`, run `walk` over all posts fetched so far (tip first). It returns a flaw, the next
id to fetch (the last post's parent), or a proof. Checks, in this order, for each post `q` at position `i`:

| # | check | flaw |
|---|---|---|
| W0 | 1 to 33 posts in hand | `%count` |
| — | claim: `check-claim` again (A4), its flaws in A4's order | A4's tags |
| W1 | claim: the first post's id equals `xtr` | `%event-id` |
| W2 | `q.author` equals the tip's author | `%author` |
| W3 | `q` is unedited | `%edited` |
| W4 | `i > 0`: the previous post's parent id is `q.id` | `%link` |
| — | **if `q` has no parent, it is the root:** | |
| W5 | it is the last post in hand; then `i >= 1` | `%link`, else `%no-event` |
| W6 | root text is exactly the word `groundwire` (3.1) | `%root-text` |
| W7 | claim: `q.id` equals the root id in `dat` | `%root-id` |
| — | **otherwise `q` is an event:** | |
| W8 | at most 32 events | `%count` |
| W9 | text parses (3.3, 3.4) | `%text` |
| W10 | nym equals `nym(who)` (claim) or the tip event's nym (no claim) | `%nym` |
| W11 | `ugn` equals the pass's (claim) or the tip event's (no claim) | `%ugn` |
| W12 | tip only, claim: `cry` equals the pass's `cry` | `%cry` |
| W13 | tip only: fief sanity (3.4) | `%fief` |
| W14 | parent id `<` own id; claim: parent id `>=` root id | `%order`; `%root-id` |
| — | if `q` is the last post in hand: **fetch its parent next** | |

When the root has been reached:

| # | check | flaw |
|---|---|---|
| W15 | event 1 is `%spawn`; no other event is | `%op` |
| W16 | no claim: `who = fig(ugn, make-dat(1, root.id))` exists and is `star-ok`; then `nym(who)` equals the tip's nym; `pass = make-pass(ugn, tip.cry, dat, tip.id)` | `%name`; `%nym` |

The checks run in exactly the order of the tables, post by post from the tip; the first failing check names the
flaw (`vectors.json` `walk` produces every one of the 20 flaw tags).

With a claim, W1+W7+W10+W11+W12 make the rebuilt pass equal the forwarded one bit for bit (dat and xtr were fixed by
A4/W1/W7, `ugn` by W11, `cry` by W12). The proof carries: `who`; `pass`; `nym`; the point (6.4); the author id;
**the handle, display name and `created_at` of the ROOT post as fetched**; root id; tip id; the event ids (event 1
first: the chain that 7.1 compares); the **tip's** reply count (information only); and `until` = the **largest**
`editable_until_msecs` over every post in hand, the root included. The walk gives the same result whatever the
reply counts of the posts are, the proof's own count aside.

A failed job → SILENCE, recorded by source:
- `%packet`: a negative-cache entry `cold[who] = [until tries why tip]`, back-off `2^min(tries,10)` minutes, ONLY
  for: a walk flaw, `%gone`, `%regress`, `%conflict`. `tries` restarts at 1 when the tip differs from
  the entry's. No entry for anything that is not about this chain: `%unreachable`, any `%junk`, `%busy`, `%halted`,
  `%full`, `%author-full`, `%unregistered`, `%blocked`, `%ours` (an X outage must not back honest peers off for hours).
  A packet-sourced failure never changes an existing record.
- `%manual`: the flaw is reported to the operator (add log, or the record's `why`).
- `%refresh`: the record's `why`; section 8.
- `%own`: shown on the own-ship panel.

`%gone` on a chain we have NOT pinned → SILENCE. `%gone` on a pinned chain → section 8.

### 6.3 Policy (`settle`) — the only place a verdict is built
Let `F` be our record for `who` (any status), `jl`/`jr` Jael's `/lyfe/who` and `/ryft/who` (unit scries that always
answer; `/pynt` MUST NOT be used: it blocks on fake ships). When `F` exists, `rel` is how the proof's event-id
chain stands to `F`'s pinned chain (7.1): `%same`, `%ahead`, `%behind`, `%win` or `%lose`.

| # | case | outcome |
|---|---|---|
| V1 | `who == our` | from the own-ship job (`%own`): record our own identity; give NOTHING (a verdict would overwrite our own point). From any other job (an operator add of a post of our own thread): SILENCE `%ours`, nothing recorded - the own record always describes the pass this ship runs with |
| V2 | `who` blocked | SILENCE `%blocked` |
| V3 | a stale claim. `F` exists: `rel == %behind` (the shown chain is a proper prefix of the pinned one). No `F`: `life < jl` or `rift < jr` (Jael's numbers are then the only floor) | SILENCE `%regress` (a lower life on the same chain is a silent key rollback in Jael) |
| V4 | `rel == %lose`: the shown chain is the LATER branch of a fork (7.1). Also `rel == %same` with a pass other than `F.pass` (X served other content at a pinned id) | SILENCE `%conflict`; for `%lose` remember the shown tip as `rival`. A later branch is never installed, however long it is and whatever its life is |
| V5 | `pass == F.pass`, `F` verified, `jl == life` | NO-OP: refresh the record (reset strikes; attested if packet; the handle, name, date and reply count shown are updated). Never re-give an identical point: each `%full` lifts an operator's manual snub and resets qos |
| V6 | otherwise: first install, `rel == %ahead` (newer events on the pinned chain), `rel == %win` (a fork switch, 7.1), or re-install of the pinned chain after stale / forget / Jael lost the point | continue |
| V7 | only when `F` does not exist (a new record is needed): the table has room (below) | SILENCE `%author-full` or `%full` |
| V8 | (removed: there is no "settled tip" rule. Appendix E) | |
| V9 | registered: a `/writs` subscriber exists | else re-send `%anex`, SILENCE `%unregistered`; the record is not changed |
| V10 | `rel == %win` (any source); or the source is not `%packet`, `jr` is known and `rift > jr` | first `%ruin` (10.5), then POSITIVE |
| V11 | | POSITIVE: `%verdict [%x who `point]`, the point as given by 6.4 (a fief Jael holds is kept); store the record. On `%win` the record's `rival` is the tip of the chain it replaced |

**Replies decide nothing.** Anyone on X can reply to anyone's post, so a tip with replies under it is the normal
case, not a warning: it verifies exactly as a tip without. The reply count of the tip is kept on the record and
shown as information; no step of 6.1, 6.2 or this table reads it. There is no operator "accept" and no policy
setting about replies.

**Table room (V7).** One X account can back any number of names (one root, many `ugn`; each needs one `%spawn`
reply), so the table is rationed:
- at most **2,048** records in all, of which at most **1,536** installed from a packet; the other 512 are reserved
  for the operator (`%manual`) and `%own`. An operator recheck of a packet-installed record makes it `%manual`.
- a packet-sourced job is refused (`%author-full`) when **4** records already carry the same X author id, whatever
  their status. The operator's add-by-URL is not subject to this.
- when a share is full, one record that is NOT `%verified` (`%stale` or `%forgot`; for the packet share, one that
  was packet-installed) is evicted, the one checked longest ago; if there is none: `%full`.
- a `%verified` record is NEVER evicted (eviction would be a withdrawal an attacker can drive). The operator frees
  room with `forget`. Section 14.11 states what remains.

### 6.4 The point
`[rift life keys=(my [life [2 pass]] ~) sponsor fief]`: exactly one key, at `life`, crypto-suite 2, the pass
bit-identical to the comet's own.
- fief present: `fief = `[%if ip port]`, `sponsor = `who` (self). Ames pins the route to the fief; no relay traffic.
- no fief: `fief = ~`, `sponsor = ~`. The peer is reachable only on the lane it was last heard on (it must speak
  first). `sponsor = `who` here would make it unreachable even for acks.
- Declared sponsors do not exist in v1, so %x can never create a sponsor cycle (a cycle hangs Jael's `+saxo`).
- **A fief that Jael holds is never withdrawn** (`give-point`). Let `had` be the fief Jael holds for `who`: the
  entry for `who` in Jael's `/fief` scry (its whole route table; it always answers), read when the verdict is
  built. If the chain states NO fief and `had` exists, the point GIVEN is the chain's point with `fief = had`
  and `sponsor = `who``; in every other case (the chain states a fief, the same or another one; or Jael holds
  none) it is the chain's point unchanged. This holds wherever a verdict is built: newer events, a fork switch,
  a re-install, a first install on a ship whose Jael still holds a fief from an earlier record.
  Why: given a point without a fief for a ship whose fief it holds, Jael deletes the fief and gives a `%fief`
  effect with NO fief; Ames hands it to the runtime, and the release runtime dies on it (`home: bailing out`
  in `_ames_fief`, which reads the tail of the null fief). Seen live, twice, before this rule existed
  (`docs/TESTING.md` 9.4): once on a fork switch and once on a plain update, so it is not a fork matter. The
  event is committed before the effect runs, so the ship comes back holding the new point; the cost was one
  dead runtime per such event, at every verifier that held the fief.
  The RECORD keeps what the thread states (no fief), so the UI shows no address while Jael and Ames keep
  routing to the last stated one. A comet gets its route corrected by stating a fief in a later event (a fief
  CHANGE is an ordinary `%fief` effect and works). Consequences: 14.6, 14.16.

---------------------------------------------------------------------------------------------------
## 7. Pin, fork rule and floor
- The chain accepted for a comet is pinned: its pass, its tip and **its event ids, event 1 first**. A record is
  never deleted by a stale notice or by "forget"; it only changes status (`%verified` / `%stale` / `%forgot`), and
  in every status it is the pin that 7.1 compares against.
- Records are lost only by eviction of a non-verified record when the table is full (6.3), by `|nuke`, or by
  entering test mode (section 12). Then Jael's `/lyfe` and `/ryft` are the only floor (V3), and they are empty after
  a stale notice. Stated limitation.
- A code update MUST NOT lose them. `+on-load` reads the state of every released version and migrates it; given a
  state it cannot read it CRASHES. Gall then abandons the reload and the running agent keeps its code and state (on
  the release kernel Clay refuses the whole commit as well: seen live, `docs/TESTING.md`). It never falls back to
  an empty state (that would silently drop every pin, the blocklist and the floor).
  **State 0 → state 1** (the first release → this one): the `strict` setting, the operator accept carried by jobs
  and queue entries, and the `accepted` / `loose` flags of a record are dropped, with the negative-cache entries
  whose tag is `%unsettled`. Everything else is kept unchanged: every record with its pass, tip, event ids, life,
  rift, status, source, `attested`, strikes and `rival`; jobs in flight and the queue; the blocklist; the add log;
  the bucket; the breaker; the refresh interval; the CSRF token; test mode. A record's `checked` (now: the last
  time it verified) is its old `checked` when the record carries no failure, else its `first`; `tried` is its old
  `checked`; the root's `created_at` was not kept and is empty until the next check. After that migration the ship
  walks its own chain once.
- Background refresh NEVER installs a different key: it re-walks the pinned pass only. A key change for a pinned
  identity - newer events, or a fork switch - comes only from a `%jael-writ` (Ames checked the signature of the
  tweaked key) or from an explicit operator add.
- `attested` is true only when a `%jael-writ` from Jael carried exactly the pinned pass (`%jael-writ` pokes whose
  `sap.bowl` is not `/jael` are ignored, section 10): the pass was INSTALLED from such a writ, or a later one
  confirmed it (A8, V5). Ames checked that packet's signature against the tweaked key.
- **On release, `attested` is reached only on the packet path.** Ames drops an attestation from a peer it already
  knows at that life, and asks Jael only when Jael's `/lyfe` is empty or lower than the packet's life. So a peer that
  was first installed by add-by-URL at life L stays not attested until (a) its next life (a `%breach` or `%rekey`
  event: the packet then carries a higher life and is forwarded), or (b) a stale notice or `forget` removed the
  point and the peer attests again. The UI labels: attested → "verified"; installed by the operator and not attested
  → "added by operator (X-only trust)"; any other not-attested record → "thread valid (not attested)".
- A thread can be valid for a name nobody can sign for (someone copies another comet's `ugn`/`cry` under their own
  root); only `attested` says that somebody holds the signing key.

### 7.1 The fork rule
A **fork** is two distinct posts that are both by the thread's author (the same numeric author id as the root),
both direct replies to the SAME parent (the root, or an event), and both valid events of the same comet (3.2 to
3.4; the same `ugn`, so the same name). **The canonical child is the EARLIER one: the numerically LOWER post id**
(X ids are time-ordered snowflakes). Everything below a losing child loses with it.

A reply by another account is never an event (W2), so it is never a branch. A reply by the author that is not a
valid event, or was edited, is not a branch either. Two `%spawn` replies with DIFFERENT signing keys are two
different comets (two names), not a fork: both can be held.

The verifier applies the rule to what it is shown. For a comet it holds a record of, let `P` be the pinned event
ids and `S` the event ids of a chain that just verified for the same comet (event 1 first; both chains start at
the same root, which is in the name). `relate(P, S)` is:

| case | when | result | what the verifier does |
|---|---|---|---|
| (a) | `S == P` | `%same` | nothing new: confirm (V5), or give the same point again if Jael lost it (V6) |
| (b) | `P` is a proper prefix of `S` | `%ahead` | a normal update: newer events (V6) |
| (c) | `S` is a proper prefix of `P` | `%behind` | a stale claim: ignored (V3, `%regress`) |
| (d) | they differ first at position `i` (same parent, different child) and `S[i] < P[i]` | `%win` | **the shown chain wins and REPLACES the pin**, even if it is shorter, and even if it carries another key at the same or a lower life or rift (V6, V10, V11) |
| (d) | they differ first at position `i` and `S[i] > P[i]` | `%lose` | the shown chain loses: ignored (V4, `%conflict`, negative-cached on the packet path), and its tip is remembered as `rival` |

Only the first difference counts. The rule does not depend on the order in which the two chains are shown: loser
then winner ends with the winner pinned (a switch), winner then loser ends with the winner pinned (the loser is
ignored). `vectors.json` `fork` has 22 cases, reproduced by `relate` in both implementations.

**A fork switch** (case d, `%win`) is a change of continuity: the earlier branch belongs to another pier with
another messaging key. The verifier therefore first passes `%ruin` for the ship to Jael and then gives the
verdict (10.5), from any source, whatever the two lives are; the record keeps its `first`, takes the winner's
proof, and stores the replaced chain's tip as `rival`. The verdict's point is built by 6.4 like any other: if the
winning branch states no fief and Jael holds one for the comet, that fief stays.

**Limitation, stated honestly.** A reader by id cannot enumerate the replies of a post. A verifier that has only
ever been shown the later branch cannot know that an earlier one exists: it follows the later branch. It
converges as soon as ANY packet or operator add shows it the earlier branch (case d). Until then two verifiers
can hold different keys for one name. Section 14.5 has the consequences.

---------------------------------------------------------------------------------------------------
## 8. Refresh and withdrawal
- Each record has a due time: last check + refresh interval (default 24 h, settable 1 h .. 7 d) + up to 1 h of
  per-ship jitter; and if `edit deadline + 2 min` is still in the future, `due = min(due, edit deadline + 2 min)`.
  The edit deadline can only make a re-check earlier, never later. The sweep timer never fires sooner than 1 minute
  after it is armed, and starts at most 4 due records per sweep.
- A refresh re-walks the pinned pass. Result valid → V5 (or V6..V11 if the record was `%stale` and the chain is valid
  again: a fresh positive verdict). The handle, name, date and reply count shown are updated; replies under the
  tip change nothing else. Nothing is fetched forward: a refresh cannot discover newer events or a fork.
- **Strike**: a re-walk of the pinned pass of a `%verified` record, by a job that is NOT packet-sourced (a refresh,
  an operator recheck), that (a) hits `%gone` and a canary fetch of post id 20 made right after it returns `%post`,
  or (b) finds a post `%edited`. No other result is a strike (`{}`, 4xx, 5xx, timeouts, junk, or any other flaw: a
  rendering change at X must not withdraw every chain).
- **Strikes are spaced.** An observation counts as a strike only if the record has no strike yet or the latest one
  is at least 1 hour old; an earlier observation is ignored (two rechecks inside the CDN's 60 s cache see the same
  tombstone and are one observation, not two).
- Re-check after strike 1 at +1 h, after strike 2 at the later of +1 h and first strike + 24 h. A valid result clears
  the strikes.
- **`%stale-notice`** is given only when: 3 strikes, the first at least 24 h ago, the record is `%verified`, the
  breaker is closed, and the agent is registered. Also on operator `forget` or `block` of a verified identity.
  It wipes flows on OUR side only and release Ames cannot solicit a re-attestation, so it is the last resort.
- Never `%fail`. Never a stale notice for `our`. Stale records stay on the refresh list.

---------------------------------------------------------------------------------------------------
## 9. Unsolicited add-by-URL
This is REQUIRED, not a convenience: on release it is the only way two %x comets first meet (an attestation needs the
receiver's current life; sendkeys goes through the numeric star, which does not verify %x).

1. The operator pastes the URL of the NEWEST event post of the peer's thread (for a new comet: its `%spawn` reply).
   The UI/tool extracts the digits only; the handle in the URL is never used.
2. Job with a bare tip id: walk tip → root with no claim (6.2), deriving `who` and the pass from X alone (W16).
3. Same policy as 6.3, the fork rule included. Replies under the tip change nothing. If this ship already holds
   that comet: the same chain is confirmed; a chain with newer events is installed; an older event of the pinned
   chain is refused (`%regress`); the later branch of a fork is refused (`%conflict`); the earlier branch of a fork
   REPLACES the pinned chain (7.1). The UI reports which of these happened.
4. The record is "added by operator (X-only trust)". On release it does NOT become attested when the peer later
   sends packets at the same life (section 7): Ames, knowing the peer, drops its attestation. It becomes attested at
   the peer's next life, or if the peer's own attestation reached this ship BEFORE the operator added it.
5. A can then message B if B has a fief; B verifies A from A's attestation packet. B must run %x.

Add-by-URL trusts X alone: whoever controls the X account (or a lying CDN) can make an operator who adds a URL
install a new `cry` - at a higher life (newer events), or at ANY life through an earlier branch of a fork (7.1).
The packet path cannot be driven that way without the ring.

---------------------------------------------------------------------------------------------------
## 10. Jael contract (exact nouns)
Agent `%x`, desk `%x`, path `/writs` (permanent).

1. Registration: `[%pass /anex %arvo %j %anex /writs]` from `+on-init`; again from `+on-load` and before any give
   whenever `sup.bowl` has no `[our /writs]` subscriber (an identical repeat is idempotent in Jael and Gall).
   Never from a poke by another ship.
2. `+on-watch [%writs ~]`: `?> &(=(our src.bowl) =(/jael sap.bowl))` and nothing else (no scry, no give). Only Jael
   can subscribe, so "a `[our /writs]` subscriber exists" means "Jael is listening" (a local agent or an Eyre
   channel on `/writs` would otherwise make %x believe it is registered while Jael is deaf). Jael sends the watch
   as `%g %deal [our our /jael]` and Gall hands that path to the agent as `sap.bowl`. Verified on a ship running the
   release kernel (`docs/TESTING.md`): the watch is accepted, a `%writ` task given to Jael reaches the agent with
   `sap.bowl == /jael`, and the same noun poked from the dojo arrives with `sap.bowl == /gall/dojo` and is ignored.
   `install-desk` step 6 remains the gate on every install: if the watch is ever refused the agent is not registered.
3. Pokes, mark `%noun`, `?> =(our src.bowl)`, decoded with `;;` under `mole` after matching the head tag:
   `[%jael-writ dom=@tas who=@p pass=@]` and `[%jael-anew dom=@tas]`. Both are IGNORED (no crash, no job) unless
   `sap.bowl == /jael` and `dom == %x`. Every accepted `%jael-writ` is source `%packet`: there is no way for a writ
   to be treated as an operator action (operators use `%add` and `%recheck`). Unknown provenance fails closed.
4. `%verdict`: `[%give %fact ~[/writs] %verdict !>(`verdict`[%x who `point])]`. `res` is never `~`.
5. `%ruin`, only in case V10 (a fork switch from any source, or a rift increase that did not come from a packet):
   `[%pass /ruin %arvo %j %ruin (silt ~[who])]`, emitted in the same event as the verdict and before it.
   **The card sequence of a fork switch is exactly two cards, in this order:**
   1. `[%pass /ruin %arvo %j %ruin (silt ~[who])]`
   2. `[%give %fact ~[/writs] %verdict !>(`verdict`[%x who `point])]`, `point` being the WINNING chain's point as
      6.4 gives it (its keys, life and rift always; its fief, or - when it states none and Jael holds one - the
      held fief with `sponsor = `who``).

   Why this leaves Jael and Ames with the winning point even when its life or rift is equal to or lower than what
   they hold (release kernel, `origin/gw/release` d59b63d; line numbers of `sys/vane/jael.hoon`, `ames.hoon`,
   `gall.hoon`):
   - Jael stores a verdict's point with no comparison at all: `+take` on a `%verdict` (jael 947-969) calls
     `public-keys:feel` with `[%full (my [ship point] ~)]`, which replaces the whole stored point
     (`(~(uni by pos.zim) points)`, jael 1361). The only rift test there (jael 1381) signals a breach when the
     rift goes UP; a lower or equal one is stored silently. So after card 2 Jael's `/lyfe` and `/ryft` are the
     winner's.
   - Ames hears the verdict as `[%sybl %full ..]` (jael 969) and, if it tracks the ship, as `%public-keys %full`
     (jael 1397). Both reach `+on-publ-full` (ames 12461), which calls `+sy-put-ship` (ames 13310): it sets
     `life`, `rift`, `public-keys`, `pass` and `symmetric-key` of the peer from the point unconditionally
     (ames 13339-13343). So Ames ends with the winner's key at the winner's life.
   - A verdict alone would leave the peer's message flows (bones, sequence numbers) in place under a new key, and
     the winning branch is another pier that never saw them. `%ruin` (jael 788-799) gives
     `%public-keys %breach` for the ship to EVERY subscriber duct: Ames `+on-publ-breach` (ames 12223) drops all
     state of a `%known` peer except its pki data (ames 12272) and cancels its timers; Gall `+mo-breach`
     (gall 463) drops the subscriptions to and from it. For a ship Ames holds as `%alien` or not at all it is a
     no-op.
   - The order within the event does not matter for the end state: a breach keeps the pki data and wipes the
     rest, a `%full` rewrites the pki data and keeps the rest; `%ruin` is emitted first so that no packet is
     sent on an old flow with the new key in between.
   - `%stale-notice` followed by `%verdict` is NOT used for a switch: Jael honours a stale notice only for a ship
     in its `hep` set (jael 999) and tells only Ames (`%sybl %stale`), not Gall, so subscriptions would dangle.
   - After the switch the losing pier's attestation (at any life above the winner's) is still forwarded by Ames
     (ames 5768, 5793: its life is higher than the one now known) and is refused by V4, negative-cached.

   **Observed** on a fake ship booted from the release pill (`docs/TESTING.md` 9.3, 9.4), the nouns read back
   from Jael (`/lyfe`, `/puby/<who>/<life>`, `/fief`) and from Ames (its peer state for `who`):
   - by operator add, pinned life 3 / rift 1 with a fief → winner life 1 / rift 0: Jael's `/lyfe` is `[~ 1]`,
     `/puby/<who>/1` is the winner's pass, `/puby/<who>/3` is `~`; Ames holds life 1, rift 0 and the winner's
     pass. So a LOWER life and a LOWER rift are installed by these two cards;
   - by a `%writ` task through Jael (the packet path), pinned life 3 / rift 1 → winner life 2 / rift 0, and
     pinned life 4 → winner life 4 with another key: the same, at a lower and at an EQUAL life;
   - the later branch shown again (by URL, by packet, in its longer and its shorter form): nothing is given,
     Jael and Ames are unchanged, the packet-path claim is negative-cached `%conflict`.
   The first of these switches DROPPED a fief and killed the runtime; 6.4 exists because of it. With 6.4 the
   third one (a winner with no fief while Jael held one) leaves Jael and Ames with the winner's key and life
   and the held fief, and the runtime alive.
   **NOT observed: what `%ruin` does.** A fake ship's Jael records no `%public-keys` subscriber at all (its
   `/subscriptions` scry is empty: fake ships are answered with synthetic keys), so there `%ruin` reaches
   neither Ames nor Gall: the peer's flows were still present after every switch. The flow reset is source
   reading only until it is run on a ship with real keys (section 14.10).
6. `%stale-notice`: `[%give %fact ~[/writs] %stale-notice !>(`stale-notice`[%x who])]`.
7. `%anew-response`: on `%jael-anew` with `dom == %x`, if `our` is a comet whose own pass (Jael `/deed` at life 1,
   else `nol:nu:cric` of `/vein/<life>`) passes `check-claim` for `our`:
   `[%give %fact ~[/writs] %anew-response !>(`anew-response`[%x own-pass])]`. Otherwise nothing.
8. NO other mark is ever given on `/writs` (anything else is cast to udiffs and crashes Jael's take). No UI
   subscription path exists. %x gives no `%azimuth-udiffs`.
9. Molds are local mirrors (`sur/x.hoon`); one test file pins them to `verdict:jael` etc. on a real kernel.

---------------------------------------------------------------------------------------------------
## 11. Own ship
- Acts for itself only if `our` is a comet and its own pass passes `check-claim` (a %gw-btc comet running %x as a
  verifier gives nothing for `our`).
- On init/load and on the refresh schedule it walks its own chain and shows the result: the mnemonym, the X handle
  and display name, the numeric author id, the root and tip ids, the number of events, life and rift, the fief, the
  root post's date, the time of the last successful check, and the tip's reply count (information: replies under
  our own posts are no problem). It compares the thread's life/rift with Jael's `/lyfe/our` and `/ryft/our` and
  shows an error if they differ.
- The own record comes from the own-ship job only (V1) and is not subject to the fork rule: it describes the pass
  this ship runs with. A ship cannot see by itself that its own thread has an earlier branch (14.5).
- Key change for a running ship: `%breach` only (new messaging seed, same signing seed, new pier from a feed at
  life+1 / rift+1). The signing key can never rotate on release.

---------------------------------------------------------------------------------------------------
## 12. Local surface
- Every `%noun` poke and the `/writs` watch: `src == our` (crash otherwise). Operator actions are `%noun` pokes
  (`CONTRACT.md` 4.4). The two Eyre entry points are the exception and MUST NOT assert on `src`: the
  `%handle-http-request` poke and the `/http-response/...` watch arrive with the REQUEST's identity as `src` (a
  guest @p for an unauthenticated browser), and they must work for the login redirect and the static files.
- HTTP under `/apps/x`: the page needs an Eyre session (else 307 to login); API GETs need one (else 401); every
  change is a POST that needs the session, `content-type: application/json` and header `x-csrf-token` equal to a
  128-bit token served only in the authenticated state GET (Eyre's cookie has no SameSite attribute). The HTTP
  handler never asserts on `src`; it answers 401/403.
- Settings, operator only (a `%noun` poke or the UI): the refresh interval (section 8). There is no other
  setting. `+on-init` and the state migration write every field of the state explicitly: no value comes from a
  mold's default (the default of a Hoon loobean is YES).
- Operator actions: `%add` (a tip id), `%recheck`, `%forget`, `%block`, `%unblock`, `%refresh`, `%api-base`.
- X strings are hostile: rendered with `textContent` only; strict CSP; `referrer-policy: no-referrer`; no remote
  images; links to x.com use `rel="noopener noreferrer"`.
- Stored from X, per record: ids, numeric author id, the root post's handle, display name and `created_at`
  (refreshed at every successful check; at most 64 / 256 / 32 bytes, else empty), the tip's reply count, the edit
  deadline. No post text is persisted; no X content is sent to other ships.
- Test mode: a `%api-base` poke points fetches at a loopback mock (`http://127.0.0.1:<port>` or
  `http://localhost:<port>` only; at most 128 bytes). It is one-way (leaving it needs `|nuke`), withdraws and clears
  everything held, allows 127/8 fiefs, and shows a permanent banner.

---------------------------------------------------------------------------------------------------
## 13. Limits (all in one place)
| bound | value |
|---|---|
| post id | 1 .. 2^63-1; 1..19 digits |
| pass | parse gate 88 bytes; valid kelvin-1 pass at most 86 |
| dat | at most 104 bits |
| events per chain | 32 (33 fetches per verification at most) |
| event/root text | 2,048 bytes |
| nym token | 2..160 bytes; data token exactly 88 or 96 |
| HTTP body | 65,536 bytes, checked before JSON parsing |
| `__typename` | 32 bytes (longer = `%junk %no-typename`) |
| handle / name / created | 64 / 256 / 32 bytes (longer = empty) |
| `editable_until_msecs` | 1..13 digits, no leading zero (else 0) |
| `conversation_count` | plain integer, at most 10 digits (else 0); information only |
| fetch deadline / attempts | 30 s / 3 (the canary: 1). Python tooling uses the same 30 s |
| jobs / packet jobs | 4 / 2 |
| queue / packet entries in it | 64 / 32 |
| token bucket | 60, +1 per whole second; a packet job starts only at 21 or more |
| breaker | 5 consecutive failed canary fetches → 1 h |
| identities / of which packet-installed / per X author (packet) | 2,048 / 1,536 / 4 |
| cold / blocklist / add log | 1,024 / 1,024 / 32 |
| cold back-off | `2^min(tries,10)` minutes, per (ship, tip) |
| refresh | 24 h default (1 h .. 7 d) + jitter under 1 h; 4 due identities per sweep; timer at least 1 min ahead |
| strikes | at least 1 h apart |
| stale notice | 3 strikes, first at least 24 h old, canary healthy |
| edit slack | 2 min after `editable_until_msecs` |
| UI POST body | 4,096 bytes |
| `%api-base` url | 128 bytes |
| CSRF token | 128 bits |

---------------------------------------------------------------------------------------------------
## 14. Security considerations and KNOWN LIMITATIONS
1. **X is the trust root.** The syndication endpoint is undocumented, has no SLA, and X's general terms restrict
   scraping. X can block or change it at any time; then nothing new verifies (fail closed) and the breaker stops
   withdrawals. X, its CDN or a TLS MITM can deny any identity, and can impersonate on the add-by-URL path.
2. **A leaked ring cannot be repaired.** The tweaked signing key is the name. `%rekey`/`%breach` rotate only `cry`.
   Whoever holds an old ring can sign attestations forever. A verifier that has the newer chain refuses them
   (A7/V3: the old tip is an earlier event of the pinned chain). At a FRESH verifier the old tip verifies by
   itself - a prefix of a valid chain is a valid chain - so **a fresh verifier can be given the SUPERSEDED key**
   and keeps it until the owner's current attestation reaches it (newer events replace it, 7.1 case b) or its
   operator adds the current tip. Nothing seen by id can prevent that (item 3).
   The kill switch is deleting the ROOT post: fresh verifiers stop at once, pinned ones after 3 strikes over 24 h.
   The thief cannot hold a verifier's breaker open to stop those strikes: nothing a packet makes us fetch moves the
   breaker (5.4), and a replayed old tip cannot put the current one in the negative cache (A6).
3. **Neither a newer event nor another branch can be seen by id.** A reader by id cannot list the replies of a
   post. A verifier learns of a newer event, or of an earlier branch of a fork, only when a packet or an operator
   add shows it one. The reply count is NOT used as a hint: anyone can reply, so it says nothing (Appendix E).
4. **Replies are not a signal, and not a weapon.** Nothing a stranger posts under any post of a thread can block,
   delay, flag or change an identity at any verifier: other accounts' replies are never fetched and never count.
   The price is item 2: a fresh verifier cannot tell that the tip it was shown has a newer event under it, so it
   can be given a superseded key (an old `cry`, or a leaked old ring) until it hears the newer life. It is never
   given a key the thread did not state.
5. **Forks.** The account holder can post two valid event replies to one post (two `%spawn` replies with one
   signing key, or two key changes under one tip) and run two piers. The fork rule (7.1) names one winner for
   everybody - the earlier reply - but each verifier applies it only to the branches it has been shown:
   - a verifier that was only ever shown the LATER branch follows it, and disagrees with the others until any
     packet or operator add shows it the earlier one. No verifier can detect a fork by itself;
   - the ship that runs on the losing branch cannot see that it lost: its own record comes from its own pass
     (V1). Peers that learn of the earlier branch drop it (`%ruin`) and from then on ignore its attestations;
   - **the rule cannot be driven after the fact**: ids only grow, so a reply posted LATER can never displace a
     sibling that already exists. Whoever gets hold of the X account later can append events under the tip (that
     is what controlling the account means, section 9), but cannot fork an existing event away;
   - **an event cannot be withdrawn by deleting it.** A verifier that pinned a chain keeps it as the pin when its
     posts are deleted (the record goes `%stale` after 3 strikes over 24 h, and stays the pin). If the owner
     deletes an event and posts a replacement under the same parent, that replacement has a HIGHER id: verifiers
     that saw the deleted one refuse it (`%conflict`) for good, while fresh verifiers take it. v1 has no operator
     override; such a verifier recovers only by losing its records (`|nuke`). Owners MUST NOT delete event posts
     to "redo" them; the only delete that means something is the root (item 2);
   - posts are not signed, so on the add-by-URL path a fork needs only the X account, not the ring: an earlier
     event reply that the account holder (or a thief of the account at that time) posted and left in place wins
     at every operator who is shown it. The packet path needs the ring for either branch.
   Preventing forks, instead of resolving them, needs `cry` committed in `dat` (miner change).
6. **Reachability.** Only ships running %x can verify an %x comet; today's Groundwire sponsor and %gw-btc comets
   cannot hear one at all. A comet with no fief can only speak first, to peers that have a fief and already added it.
   Two fief-less comets cannot talk. A fief publishes the owner's IP next to their X handle, and **it cannot be
   withdrawn**: a verifier whose Jael holds a comet's fief keeps routing to that address when the thread stops
   stating one (6.4, 14.16), across restarts, until the thread states another fief.
7. **Stale notices are blunt.** They reset flows on one side; recovery needs the peer to re-attest or a refresh to
   see the chain valid again. A wrong one costs a conversation, never a key.
8. **Lost records lose the pin** (section 7): eviction of a non-verified record, `|nuke`, test mode. With no
   record only Jael's `/lyfe` and `/ryft` are a floor (V3). After a `|nuke` Jael still holds the old points, so the
   earlier branch of a fork is then refused (`%regress`) wherever its life or rift is below what Jael holds, until
   Jael loses that point.
9. **Kernel issues outside %x**: Ames allocates alien state and a Jael subscription per junk name; `com:nu:cric`
   bails through `mole` on a hostile mat (also inside Ames); `scap` is nondeterministic on non-points; `+saxo` has no
   depth bound; suspending or holding desk `%x` makes Jael snub every ship %x vouched for; the release runtime
   dies on a `%fief` effect that REMOVES a fief (item 16), which Jael emits for any point without a fief that
   replaces one with a fief - whoever gives it.
10. **What has and has not been run on a live ship.** Run on a fake ship booted from the release pill
    (`docs/TESTING.md` has the commands and outputs): `sap.bowl == /jael` for Jael's watch and for its pokes; Jael
    taking a `%verdict` (the point appears under `/lyfe`), a `%ruin` followed by a `%verdict`, and a `%stale-notice`
    (the point is gone); `+on-load` re-registering when Jael's watch is missing; a crash in `+on-load` — the release
    kernel then refuses the whole commit, so the desk revision does not move and the old agent keeps its code and
    state; coexistence with `%gw-btc` as a second registered domain; the docket tile's charge; the HTTP surface.
    Seen there and worth knowing: after `|nuke` + `|revive` Jael holds TWO watches on `/writs` (its own re-watch
    after the kick, queued by Gall, plus the one the repeated `%anex` causes), so every fact is delivered twice until
    the next restart of the subscription; Jael applies the same point twice, which is harmless. On a fake ship
    `/ryft` always answers `[~ 0]`.
    Run there for the fork-rule change (`docs/TESTING.md` section 9): the state 0 → state 1 migration, by
    committing this version over the first release's running agent (records, pins, blocklist, add log, bucket,
    CSRF token, refresh interval and test mode kept; the `%unsettled` cold entry dropped; Jael's watch and points
    untouched; no `%load-failed`); fork switches by operator add and by a `%writ` through Jael, to a LOWER and to
    an EQUAL life and a lower rift, read back from Jael (`/lyfe`, `/puby`) and from Ames' peer state; the later
    branch ignored afterwards; the prefix update, the stale prefix, a foreign author's reply to the tip, two
    `%spawn` replies with different signing keys held as two comets; a fief change; and both ways of dropping a
    fief (6.4), which killed the runtime before the rule and do not with it.
    NOT run, and not runnable on a fake ship: the effect of `%ruin` (10.5: a fake ship's Jael has no
    `%public-keys` subscriber, so the breach reaches neither Ames nor Gall), and what Ames does with the losing
    pier's packets afterwards.
    NOT run: anything on a real comet — a `-k` first boot with a loopback lamp stub, the own-ship chain (`/deed`,
    `/vein`), `%anew-response`; Ames promoting an alien on our verdict and two %x comets exchanging packets; what
    `%ruin` then `%verdict` does to Ames flows; a real post in the exact `%spawn` layout, and whether X stores the
    text byte for byte (`xgw finalize` fetching the posted reply and running the verifier is the gate for these
    two). Not tested against X: any fetch at all (every live fetch went to the mock); a post whose `text` exceeds
    2,048 bytes; how the endpoint answers for protected, withheld or age-gated posts (whatever it is, it cannot
    move the breaker).
11. **The identity table can still be filled, at a price.** Each X account gets 4 packet-installed names per
    verifier, so filling the packet share (1,536) takes 384 accounts. Until the operator forgets them, new peers can
    then only be added by URL (the 512 reserved places). Verified records are never evicted.
12. **One canary.** Strikes and the breaker both lean on post id 20. If X removes it, no strike is ever counted, so
    pinned verifiers never withdraw (the kill switch of item 2 then reaches fresh verifiers only), and failed canary
    fetches count toward the breaker until any ordinary `%post` resets it.
13. **`attested` is rare on release.** An operator-added peer is not upgraded to attested at the same life (section
    7). For such a peer the X account alone is the credential.
14. **The breaker is slow on a small ship.** Only non-packet jobs fetch the canary, so a ship with few records
    notices an endpoint change slowly. Every job still fails closed meanwhile.
15. **The bucket is shared.** The packet floor is tested when a job starts; two running packet jobs can still spend
    the bucket down to 0 (up to 33 fetches each). An operator job that then finds it empty ends `%busy` and is
    simply run again.
16. **A fief, once given, stays (a runtime defect of the release).** The release runtime dies when Arvo tells it
    that a peer's fief is gone (`home: bailing out`, stack `_ames_ef_fief` → `_ames_fief` → `u3m_bail`: that
    function of the runtime's Ames driver takes the tail of the fief it was just told is absent; found by the
    live run, `docs/TESTING.md` 9.4). %x therefore never gives Jael a point that drops a fief Jael holds
    (6.4): the keys, life and rift change, the route does not. What that costs: a comet whose newer event states
    no fief - and the winning, fief-less branch of a fork - is still routed to at the old address by every
    verifier that held it (in a fork that is the LOSING pier's address; it receives packets it cannot read).
    Such a comet is reached again only once its thread states a fief, so an owner who wants to move MUST state
    the new address rather than drop the old one. The verifier's UI shows what the thread says (no address).
    **The first release's agent has no such rule**: a first-release verifier that holds a peer's fief is killed
    (its runtime exits, once per such event) when that peer's next event drops the fief. Upgrading the agent
    is the fix on the %x side; the defect itself is in the runtime, and when it is fixed this rule should go.

---------------------------------------------------------------------------------------------------
## 15. Network bootstrap reality
A fresh %x comet boots from the release pill with a loopback stub in place of the gateway, so it starts knowing
nobody. Its 14 baked desks will try OTA syncs to the release sponsor forever (that sponsor cannot verify it) and Jael
polls an Ethereum node; harmless noise. Its only peers are %x ships whose operators exchanged thread URLs:
A adds B's tip URL, B adds A's (or B simply hears A's attestation and verifies it from X). At least one of each pair
needs a fief. A useful network needs one well-known %x ship with a fief that everyone adds first.

---------------------------------------------------------------------------------------------------
## 16. Not in v1
| cut | why |
|---|---|
| Negative verdicts (`res=~`) | permanent snub on release; no thread failure is attributable (replay, mutable X) |
| Declared sponsors, the `%spon` udiff, any udiff | cycle hazard that cannot be checked robustly; today's sponsor does not run %x; not in the user's requirements |
| Forward discovery / fxtwitter hint | third party sees every watched thread; its omissions are invisible; untestable |
| t.co / `entities` restoration | lossy second text channel, attacker-steerable, no fixture |
| Own-ship live `%rekey` | Jael `%rekey` + `%keys` udiff path never run; peers verify `%rekey`, tooling emits only `%spawn` and `%breach` |
| Fief change without a new event | every event restates the full state; tooling changes it only at breach |
| `%turf` / IPv6 fiefs | runtime handles `%if` and `%turf` only; DNS adds a resolver dependency |
| Global post cache, `verb`, threads/spider | state and files with no measured gain |
| Fork prevention (`cry` committed in `dat`) | needs miner changes; v1 resolves forks instead (7.1) |
| Fork detection (listing the replies of a post) | no by-id endpoint lists replies; a third-party index was cut (above) |
| An operator override of the fork rule; withdrawing an event by deleting it | the rule must give every verifier the same answer from the posts alone (14.5) |
| A "settled tip" rule, `strict`, operator accept | anyone can reply on X: a reply count proves nothing and gave strangers a lever (Appendix E) |
| Automated posting, X API credentials | the human posts; the tool only reads |
| Service manager, Windows, Intel macOS | no release build / out of scope |

---------------------------------------------------------------------------------------------------
## Appendix A. Resolution of critic findings
A = accepted, R = rejected, M = moot (the feature was cut). Numbers are the critics' summary numbers.

**protocol-security.** M1 A (V8; forward lookup replaced by fail-closed + operator accept, hint cut; fail-closed
became the `strict` setting only, Appendix D; V8, `strict` and the accept were then removed, Appendix E). M2 A (section 7;
floor from the record and Jael `/lyfe` `/ryft`, not `/pynt`). M3 A. M4 A (`settle`). M5 A (W1/W7/W10-W12). M6 M
(no declared sponsors: self with a fief, else `~`). M7 A. M8 A. M9 A (3 strikes / 24 h / canary). M10 A.
S11 A. S12 A (xtr = tip). S13 A (`attested`). S14 A. S15 A. S16 A. S17 A except "drop `ugn` from later events": R,
one data layout for every op is simpler and `ugn` equality is checked. S18 A.

**kernel-contract.** M1 A (6.4). M2 M (no sponsor is ever declared or given, so no cycle). M3 A. M4 A (section 9).
M5 A (V10; not run live). M6 A. M7 A (single-id xtr is canonical; rebuilt pass equality). M8 A (`finalize` asserts;
agent compares). M9 A. M10 A. S11 A. S12 A. S13 M. S14 A (field removed). S15 first R, now A (Appendix B, K6):
`+on-watch` and the Jael pokes are gated on `sap.bowl == /jael`. S16 A. S17 A.

**x-platform.** M1 A. M2 A. M3 A (four tags; `%junk` and `%retry` are both non-evidence). M4 A. M5 A. M6 A. M7 A.
M8 A. M9 A. S10 A. S11 A (22-word list embedded; 1.14x work removes dependence on X's linkifier). S12 A. S13 A.
S14 A, simplified to the bucket/jobs/breaker of 5.4 (no separate per-id 60 s rule: back-offs already exceed it).
S15 R for v1 (see section 16). Notes 16-18 adopted (96-char data; no post text stored; terms risk stated).

**tooling-ux.** M1-M15 A. S16 A (`tools/evalcheck.py`; a disagreement fails `finalize`, a missing binary only warns).
S17 split: restoration dropped (A), TLD re-mining kept (R, see x-platform S11). S18 A (Python miner is the default).
S19 A. S20 A. S21 A. Decisions: miner default Python; the human runs `xgw code`; a deleted reply frees nothing and
blocks nothing ("first reply" is not a rule), recovery is delete + post again; licence MIT, mnemonyms permission open.

**hoon-feasibility.** M1 A. M2 A. M3 A. M4 A (bound lowered to 2^63-1). M5 A with one change: FIXED length 88/96
instead of minimal canonical form (truncation is evident and the length selects the layout). M6 A. M7 A (`[%tip id]`
subject; `walk` without a claim rebuilds). M8 A. M9 A. M10 A. M11 A. S12 A. S13 R: two sightings 10 minutes apart is
too weak against a live post that tombstones; 3 strikes over 24 h. S14 A. S15 A. S16 A for injected gates
(`nym-of`, `lyfe`, `ryft`); `sein` M; monotonicity uses the record AND Jael's unit scries. S17 A. S18 A.

---------------------------------------------------------------------------------------------------
## Appendix B. Resolution of the verification round
Three verifiers re-checked SPEC, CONTRACT and the vectors (`verify-security.md`, `verify-kernel.md`,
`verify-vectors.md`). Every defect was confirmed against the source or by running it before it was changed.
A = fixed as proposed; A* = fixed, but differently (Appendix C says why).

**security.** 1 A* (5.2: over-long `text` is a `%post` with empty text; 5.4: the breaker counts only failed canary
fetches, never anything from a packet-sourced job). 2 A* (6.3 table room: 4 per X author, packet share 1,536,
512 reserved). 3 A (A6 keyed by ship AND tip). 4 A* (section 10: a writ not from Jael is ignored; every writ is
`%packet`). 5 A (floor at job start; 32 packet entries in the queue). 6 A (6.2: the list of what goes cold).
7 A (section 8: strikes at least 1 h apart, never from a packet job). 8 A (V8; see Appendix D and E). 9 A (5.4, CONTRACT `refill`).
10 A (13 digits; `due = min(..)`). 11 A (2.3: small-order `ugn` refused). 12 A* (section 7: `+on-load` crashes
instead of resetting). 13 A (section 13 and CONTRACT 2 now list the same bounds; 6.1 has the tags).

**kernel.** K1 A (sections 7, 9.4, A8; UI label). K2 A (5.2: 504 without a body is `%transport`; vectors).
K3 A (`%progress` ignored). K4 A (CONTRACT 3.5 `anex-card`; evaluated under the ivory). K5 A (CONTRACT 4.3).
K6 A (10.2). K7 A (section 12). K8 A (CONTRACT 3.8).

**vectors.** 1 A (`body_repeat`). 2 A (`expect_post`, compared field by field in both suites). 3 A (Python twin:
`NaN`/`Infinity`, lone surrogates, the `until` rule, the NUL rule; 44 new fetch vectors). 4 A (6.2; 4 vectors).
5 A* (2.3: non-canonical encodings are REFUSED; 11 new `on_curve` vectors). 6 A (43 new walk vectors; every flaw
tag is produced). 7 A (4.1). The four "guesses that held" are now stated (2.1, 5.2, 6.2).

Re-run after the changes: `ref/mkcheck.py` → `[total=270 failed=<||>]` under `urbit eval`; corrupting 8 of the new
vectors made exactly those 8 checks fail.

---------------------------------------------------------------------------------------------------
## Appendix C. Rejected review points
Each of these is a part of a verifier's proposed FIX that was not adopted; the defect itself was fixed another way.

1. **security 1 — "a mistyped `text` is also a `%post`".** Not adopted. A `text` that is missing or not a string is
   a change of X's schema, not something a claimant can put in a post; it stays `%junk %text`. The denial it enabled
   is closed anyway: packet-sourced results never reach the breaker.
2. **security 1 — "count toward the breaker only when a canary fetch right after also fails" for every job.**
   Adopted for non-packet jobs only. A packet-sourced job never fetches the canary: otherwise free names would buy
   one extra fetch each.
3. **security 2 — "evict the least-recently-attested packet-sourced record".** Not adopted. On release no
   attestation is forwarded for a known peer (kernel K1), so "least recently attested" means "installed longest
   ago": the honest, long-lived peers. Evicting a verified record is a withdrawal (stale notice, flows reset) that
   the attacker could then drive at the bucket's rate. Verified records are never evicted; the table is rationed
   instead (6.3) and the residue is stated (14.11).
4. **security 2 — "cap records per root".** Not adopted as a separate rule: a root has exactly one author, so the
   per-author cap of 4 already bounds it.
5. **security 4 — "every `%jael-writ` is `%packet`; `sap` decides only `attested`".** Made stricter: a writ whose
   `sap.bowl` is not `/jael` is ignored. Carrying a "not from Jael" writ through the job machine would need a
   second packet-like source in every rule; ignoring it fails closed and adds no risk beyond the `+on-watch` gate
   (kernel K6), which rests on the same source lines and has the same install-time check.
6. **security 5 — "or charge 2 up front and let a running job spend from the reserve".** The other offered fix
   (floor at start only) was taken; the consequence is stated (14.15).
7. **security 12 — "state it" / "refuse verdicts until migrated".** Replaced by the stronger rule that `+on-load`
   crashes on a state it cannot read, which keeps the old agent and state (section 7).
8. **kernel K1 — "optional: treat a live Ames flow as evidence of the key".** Not adopted in v1: it needs an Ames
   peer-state scry and a rule for when a flow counts; the label "added by operator (X-only trust)" is honest
   without it.
9. **vectors 5 — "say: y is taken mod p, no canonicity check".** Not adopted. Accepting an encoding with y >= p
   would make the result depend on a jet's leniency that a strict library does not share. %x refuses them (2.3);
   no honest key is affected, and a strict RFC 8032 decoder now agrees with the Hoon on every vector.

---------------------------------------------------------------------------------------------------
## Appendix D. Decision after verification: V8 does not block by default
**SUPERSEDED by Appendix E**: V8, `strict`, `loose` and the operator accept no longer exist. This appendix is kept
as the record of the intermediate decision; the section numbers it cites are those of that time.

V8 as verified failed closed on every unsettled tip. That lets any X user block an identity at new verifiers with
one reply, which is not acceptable as the default on a social network. Decision: the agent setting `strict`
(default OFF) selects the old behaviour; with it off an unsettled tip is accepted and flagged `loose` (6.3). The
cost is 14.2 and 14.4: a fresh non-strict verifier can be given a superseded key until it hears the newer life.
The tooling still REQUIRES a settled tip for the user's own new post (`xgw finalize`, `xgw breach finalize`): the
owner has just posted it, so a reply there means something is wrong. No walk, codec or fetch rule changed and no
vector changed value (270 of 270 after the change); the policy is tested in `x-core` and in the Python tooling.

---------------------------------------------------------------------------------------------------
## Appendix E. Decision: no "settled tip"; the fork rule
Decided by the owner after the first release ran on a real comet.

**What was wrong.** V8 ("the tip is settled when its reply count is 0") treated a reply under the tip as a sign
that a newer key event might exist. But anyone can reply to any post on X: a thread with no other replies is not
something the protocol may expect. The count could not tell a stranger's "nice ship" from the owner's next event;
with `strict` on it let any X user block an identity, with `strict` off it produced a permanent warning
(`loose`) on healthy identities and an "accept" button whose only honest answer was "I do not know". The tooling
refused the user's own new post when somebody had replied to it first.

**Removed, everywhere:** rule V8 and the tag `%unsettled`; the agent setting `strict` and the action `%strict`;
the record flags `loose` and `accepted`; the operator accept (the `accept` argument of `%add`, the action
`%accept`, the route `POST /apps/x/api/accept`, the UI checkbox and button); every reply-count warning; `xgw
strict`, `xgw accept`, `xgw add-peer --accept-replies`; the zero-replies requirement of `xgw finalize` and
`xgw breach finalize`. `conversation_count` is now an OPTIONAL field (5.2): parsed, stored and shown as plain
information, 0 when X gives no usable count, and read by no rule. That is the one fetch rule that changed: a
missing or mistyped count used to make the post `%junk`.

**Added: the fork rule (7.1).** What V8 was groping for is a real question - which chain is the comet's when
there are two - and it has an answer that needs no guess: between two valid event replies by the author to the
same post, the earlier one (the lower id) is canonical. A verifier keeps the event ids of the chain it accepted
and compares every later valid chain of that comet against them: identical → confirm; pin is a prefix → update;
shown is a prefix → stale; a difference → the lower id wins, and if that is the shown chain it REPLACES the pin
(`%ruin`, then the verdict: 10.5), even at an equal or lower life. The old V4 ("another key at the same life is
never installed; post one more event") is gone with it: a longer chain no longer beats an earlier branch.

**What it costs**, all in 14.2 to 14.5: a verifier that has seen only the later branch cannot know; a fresh
verifier can be given a superseded key until it hears the newer life; an event cannot be withdrawn by deleting
it; our own ship cannot see that it is on the losing branch.

**State.** The first release's state (version 0) is migrated by `+on-load` to version 1 (section 7); nothing else
is read, and an unreadable state still crashes the load.

**Found by the live run** (`docs/TESTING.md` section 9). The `%ruin`-then-`%verdict` sequence does install a
point at an equal or lower life and rift in Jael and in Ames, as read. But the first live switch went from a
branch with a fief to one without, and the release runtime died on the fief removal Jael emitted - and so did a
plain update whose newer event dropped the fief, with no fork and no `%ruin` in it: a defect the first release
already had. Hence 6.4's rule (a fief Jael holds is never withdrawn) and 14.16. The half of the sequence that
could not be shown is `%ruin` itself: a fake ship's Jael has nobody to tell.

**Vectors.** `walk` gained the proof field `created` and the fork-branch scenarios (90 scenarios); `fork` is new
(22 cases); six `fetch` cases about `conversation_count` changed from `%junk %replies` to a `%post`; a fixture
`spawn-early` was added. Every vector is reproduced by both implementations (349 checks under `urbit eval`).
