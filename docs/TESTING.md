# TESTING — what was run, how, and what came out

Everything below was run on 2026-12-02 on macOS aarch64 against the **Groundwire release**
`groundwire-alpha-2026.12.1` (`gw-vere` 4.6, `gw-base.pill`, zuse 408), on a throwaway FAKE ship (`~nec`, `-F`,
`-L`), never on a real comet and never against the real X endpoint. No secret appears here; the fake ship's web
login code was read by a script and never printed.

`$REL` is the directory the release tarball was unpacked into, `$PIER` the fake ship's pier, `$WORK` a scratch
directory. Every command is run from the repository root.

## 1. Results in one table

| what | result |
|---|---|
| `make dist` | 53 files; `verify-vendor` 22 files match `vendor/PINS` |
| commit of `dist-x/` to desk `%x` | taken: revision 1 -> 2 on the first commit; 53 files in Clay (`%ct`) |
| build on the release kernel | `sur/x`, the five libraries, `app/x`, all seven test files |
| Hoon tests, `-test /=x=/tests` | **129 arms: 129 OK, 0 FAILED, 0 CRASHED**, 7 files built, `ok=%.y` |
| teeth | 8 single-line mutations, each makes at least one arm FAIL (none crashes, none fails to build) |
| Python, `make test-py` | **136 tests OK** (1 skipped: the opt-in real-star mining test, `XGW_SLOW=1`) |
| `make test-eval` (`tools/evalcheck.py`) | `[total=270 failed=<||>]` |
| `tools/httpcheck.py` (live HTTP surface) | 30 checks, all pass |
| `node tools/ui-mock/smoke.js` | `ALL OK`; `--live` on the running agent's own state JSON: `LIVE OK` |
| live: Jael registration, `sap`, verdict, stale notice, self-heal | all as specified (section 5) |

Hoon arms per file: `tests/app/x` 17, `tests/kernel` 9, `tests/lib/x-codec` 26, `x-core` 33, `x-json` 10,
`x-post` 22, `x-verify` 12.

## 2. The ship

```
gh release download groundwire-alpha-2026.12.1 -R gwbtc/release -p groundwire-macos-aarch64.tar.gz -p SHA256SUMS
shasum -a 256 groundwire-macos-aarch64.tar.gz
bc34528bc4c5a5d9745d0094cb942c337428745a63741cd5b16ed65fcf748aa1  groundwire-macos-aarch64.tar.gz     (= SHA256SUMS, = the pin in tools/xgw/release.py)
tar -xzf groundwire-macos-aarch64.tar.gz -C $REL

tmux new-session -d -s xgw-nec -x 220 -y 60
tmux pipe-pane -t xgw-nec -o "cat >> $PIER.transcript"
tmux send-keys -t xgw-nec -- "exec $REL/gw-vere -F nec -L --loom 32 --no-dock -p 38411 --http-port 18411 --http-ip 127.0.0.1 -B $REL/gw-base.pill -c $PIER" Enter
python3 tools/shiptest.py --pier $PIER up
up: our=~nec zuse=408
```
The first boot takes about six minutes (the pill installs 14 desks). `-F` disables Ames networking, but the
pill's own agents still make outbound HTTP requests (docket globs) and retry OTA syncs forever; that noise is
theirs. Restart later with
`tmux send-keys -t xgw-nec -- "exec $REL/gw-vere -L --loom 32 --no-dock -p 38411 --http-port 18411 --http-ip 127.0.0.1 $PIER" Enter`;
stop with Ctrl-D in the dojo (`tmux send-keys -t xgw-nec C-d`).
Both were done at the end of this run: after the restart the agent was running, still registered with Jael,
the desk at revision 19, and `GET /apps/x` answered 307 to the login page.

`tools/shiptest.py` is the driver: `up`, `eval`/`show` (a khan strand through `tools/xgw/connsock.py`),
`commit` (create `%x`, mount, replace the mount with `dist-x/`, `%kiln-commit`, then CHECK that the revision
moved), `dojo` and `test` (typed into the tmux pane, read back from the transcript). Its test tally counts OK,
FAILED, CRASHED and files that did not build separately and refuses to call an empty transcript a pass.
`shiptest` below means `python3 tools/shiptest.py --pier $PIER --session xgw-nec`.

## 3. Commit and tests

```
$ make dist
verify-vendor: 22 files match vendor/PINS
dist: dist-x/ ready (53 files)
$ shiptest commit
created desk %x
committed 52 files from ./dist-x: %x revision 1 -> 2          (the first commit, before tests/kernel.hoon existed)
$ shiptest show '(lent .^((list path) %ct /(scot %p our)/x/(scot %da now)))'
52
...
$ shiptest commit
committed 53 files from ./dist-x: %x revision 18 -> 19        (the final tree)
$ shiptest test
  /tests/app/x                   17 OK   0 FAILED   0 CRASHED
  /tests/kernel                   9 OK   0 FAILED   0 CRASHED
  /tests/lib/x-codec             26 OK   0 FAILED   0 CRASHED
  /tests/lib/x-core              33 OK   0 FAILED   0 CRASHED
  /tests/lib/x-json              10 OK   0 FAILED   0 CRASHED
  /tests/lib/x-post              22 OK   0 FAILED   0 CRASHED
  /tests/lib/x-verify            12 OK   0 FAILED   0 CRASHED
7 files built, 129 arms run: 129 OK, 0 FAILED, 0 CRASHED, 0 files did not build; thread ok=y
$ make test
Ran 136 tests in 71.795s
OK (skipped=1)
python3 tools/evalcheck.py
evalcheck: [total=270 failed=<||>]
```

A refused commit is visible: when a scratch build crashed in `+on-load` (section 5.3) the same command printed
`ERROR: %x is still at revision 10: Clay did NOT take this commit (or nothing changed)`.

### Teeth

Each mutation was applied to a COPY of `dist-x/` (the repository sources were never broken), committed, and the
matching test file run; then the real tree was committed again and the full suite re-run (the 129 above).

```
=== mutation 1: lib/x-codec.hoon: '(gte (end 4 who) 256)' -> '(gte (end 4 who) 0)'
    FAILED        /tests/lib/x-codec/test-star-ok
    1 files built, 26 arms run: 25 OK, 1 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 2: lib/x-post.hoon: '(find "groundwire" (cass (trip txt)))' -> '(find "groundwire" (trip txt))'
    FAILED        /tests/lib/x-post/test-teeth-has-groundwire
    FAILED        /tests/lib/x-post/test-has-groundwire
    FAILED        /tests/lib/x-post/test-fixture-facts
    1 files built, 22 arms run: 19 OK, 3 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 3: lib/x-verify.hoon: '?.  (lth u.parent.q id.q)  |+%order' -> '?.  (lth u.parent.q (add id.q max-id))  |+%order'
    FAILED        /tests/lib/x-verify/test-walk-all-flaws
    FAILED        /tests/lib/x-verify/test-walk
    1 files built, 12 arms run: 10 OK, 2 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 4: lib/x-core.hoon: '++  packet-floor      21' -> '++  packet-floor      1'
    FAILED        /tests/lib/x-core/test-packet-floor
    1 files built, 33 arms run: 32 OK, 1 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 5: app/x.hoon: '        |                                       ::  strict: OFF' -> '        &                                       ::  strict: OFF'
    FAILED        /tests/app/x/test-loose-and-accept
    FAILED        /tests/app/x/test-init-cards-and-strict-off
    1 files built, 17 arms run: 15 OK, 2 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 6: app/x.hoon: '?.  =(/jael sap.bowl)  (nope "jael poke that is not from jael")' -> '?.  =(sap.bowl sap.bowl)  (nope "jael poke that is not from jael")'
    FAILED        /tests/app/x/test-writ-ignored-unless-from-jael-for-x
    1 files built, 17 arms run: 16 OK, 1 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 7: lib/x-core.hoon: '[%give %fact ~[/writs] %stale-notice !>(`stale-notice`[%x who])]' -> '[%give %fact ~[/writs] %stale !>(`stale-notice`[%x who])]'
    FAILED        /tests/kernel/test-fact-marks
    1 files built, 9 arms run: 8 OK, 1 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 8: lib/x-json.hoon: '?:  (gth (met 3 p.u.s) 64)  ~' -> '?:  (gth (met 3 p.u.s) 3)  ~'
    FAILED        /tests/lib/x-json/test-de-ship
    1 files built, 10 arms run: 9 OK, 1 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
```

## 4. What had to be fixed to build and pass on the release kernel

1. **`lib/test-agent.hoon` did not build.** `+do-leave` calls `(~(del by sup.bowl.s) duct [src.bowl.s path])`;
   the release kernel's `+del:by` casts its sample to the key type, so that is a `nest-fail`
   (`-need.?(%~ [i=/ t=it(/)])  -have.[it(/) @p /]`). One line changed; the file moved from `vendor/` to
   `desk/lib/` because it is no longer a byte-for-byte copy (its header says so; `vendor/PINS` has 22 entries).
2. **`tests/app/x.hoon` did not build**: `-need.?(%~ [i=#card t=it(#card)])  -have.[i=[p=@tas q=*] ...]`. Ford
   searches each star-imported library's whole context before the next import, so the bare name `card` resolved
   to arvo's `(cask)` (through `*x-verify`), not to Gall's card. The file now pins
   `+$  card  card:agent:gall` in its helper core. (The eval harness chains files differently and hid this.)
3. **`tests/kernel.hoon` did not exist.** Written: 9 arms pinning the `sur/x` mirrors and the card nouns to
   `verdict:jael`, `stale-notice:jael`, `anew-response:jael`, `point:jael`, `task:jael`.

Nothing in `sur/x`, the five libraries or `app/x.hoon` needed a change: they built and passed as written.

## 5. Live verification

### 5.1 Install, registration, the watch's provenance

```
$ shiptest dojo '|install our %x'
gall: installing %x
gall: booted %x
$ shiptest show '.^(? %gu /(scot %p our)/x/(scot %da now)/$)'
%.y
$ shiptest show '.^(? %gx /(scot %p our)/x/(scot %da now)/registered/noun)'
%.y
$ shiptest dojo ':x +dbug %bowl'
>   [ [our=~nec src=~nec dap=%x sap=/gall/dojo]
  [wex={} sup={[p=~[/jael/x/writs /gall/use/x/0w1.WGA9Q/~nec/anex /dill //term/1] q=[p=~nec q=/writs]]} sky={}]
```
`+on-watch /writs` asserts `src == our` and `sap == /jael`, so the subscriber on the duct `/jael/x/writs` proves
both: Jael took the `%anex`, and its watch arrives with `sap.bowl == /jael`. (The bowl printed here belongs to
the dojo's own `+dbug` poke, hence `sap=/gall/dojo`.)

`|suspend %x` then `|revive %x` keeps the subscription (Gall queues for a suspended agent); `+on-load` runs,
finds the subscriber and does not send `%anex` again:

```
$ shiptest dojo |suspend %x --settle 8
gall: stopping %x

$ shiptest show .^(? %gu /(scot %p our)/x/(scot %da now)/$)
%.n

$ shiptest dojo :x +dbug %bowl --settle 5
gall: not running %x yet, got %poke

$ shiptest dojo |revive %x --settle 10
gall: reviving %x
eyre: replacing existing binding at /apps/x
  [wex={} sup={[p=~[/jael/x/writs /gall/use/x/0w1.WGA9Q/~nec/anex /dill //term/1] q=[p=~nec q=/writs]]} sky={}]
  act=8
  now=~2026.12.02..21.40.09..d6e1
  byk=[p=~nec q=%x r=[%da p=~2026.12.02..21.40.09..d6e1]]
]
gall: bumped %x

$ shiptest show .^(? %gx /(scot %p our)/x/(scot %da now)/registered/noun)
%.y

$ shiptest dojo :x +dbug %bowl --settle 5
  [wex={} sup={[p=~[/jael/x/writs /gall/use/x/0w1.WGA9Q/~nec/anex /dill //term/1] q=[p=~nec q=/writs]]} sky={}]
  act=9
  now=~2026.12.02..21.40.20..27b3
  byk=[p=~nec q=%x r=[%da p=~2026.12.02..21.40.09..d6e1]]
]
```

### 5.2 `+on-load` self-heal

To get a running agent with state but WITHOUT Jael's watch, a scratch build was committed whose `+on-load`
kicks `/writs` and whose `+on-watch` refuses the re-watch. Then the real tree was committed: its `+on-load`
sees no `[our /writs]` subscriber, sends `%anex`, and Jael's watch is back.

```
## self-heal: a scratch build of the agent that kicks /writs in +on-load and refuses the re-watch
$ shiptest commit $WORK/scratch-dist
committed 53 files from $WORK/scratch-dist: %x revision 8 -> 9

$ shiptest show .^(? %gx /(scot %p our)/x/(scot %da now)/registered/noun)
%.n

## now the real dist: +on-load finds no [our /writs] subscriber and re-sends %anex
$ shiptest commit
committed 53 files from ./dist-x: %x revision 9 -> 10

$ shiptest show .^(? %gx /(scot %p our)/x/(scot %da now)/registered/noun)
%.y

$ shiptest dojo :x +dbug %bowl --settle 5
  [wex={} sup={[p=~[/jael/x/writs /gall/use/x/0w1.WGA9Q/~nec/anex /dill //term/1] q=[p=~nec q=/writs]]} sky={}]
  act=16
  now=~2026.12.02..21.41.06..d278
  byk=[p=~nec q=%x r=[%da p=~2026.12.02..21.41.00..67a3]]
]
```

### 5.3 `+on-load` on a state it cannot read

A scratch build whose `state-0` has one more field. `!<` fails, the load crashes, and on the release kernel
Clay refuses the whole commit: the revision stays at 10, the old agent keeps running with its state
(`strict` was set to true just before, and still is) and stays registered.

```
## +on-load given a state it cannot read: a scratch build whose state-0 has one more field
$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%strict &]))
(pure:m !>((en:json:html (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))) %strict))))
true

$ shiptest commit $WORK/scratch-dist
ERROR: %x is still at revision 10: Clay did NOT take this commit (or nothing changed)

%load-failed
nest-fail
-have.@t
-need.[base=@t extra=@ud]
/app/x/hoon:<[76 12].[76 36]>
/app/x/hoon:<[76 3].[87 5]>
/app/x/hoon:<[71 3].[87 5]>
~nec:dojo>
$ shiptest eval (pure:m !>((en:json:html (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))) %strict))))
true

$ shiptest show .^(? %gx /(scot %p our)/x/(scot %da now)/registered/noun)
%.y

$ shiptest show ud:.^(cass:clay %cw /(scot %p our)/x/(scot %da now))
10

$ shiptest eval (pure:m !>((en:json:html (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))) %strict))))
true

$ shiptest show .^(? %gx /(scot %p our)/x/(scot %da now)/registered/noun)
%.y
```

### 5.4 The HTTP surface (`tools/httpcheck.py`)

```
$ python3 tools/httpcheck.py --pier $PIER
ok   guest GET /apps/x -> 307 to the login page
ok   guest GET /apps/x/ -> 307
ok   guest GET /api/state -> 401 auth
ok   guest POST /api/config -> 401 auth
ok   guest GET /apps/x/app.js -> 200 javascript
ok   guest GET /apps/x/style.css -> 200 css
ok   GET /apps/x -> 200 html, CSP and the three headers
ok   GET /apps/x/ -> 200 html
ok   GET /api/state -> 200 with every key of CONTRACT 4.6
ok   state.csrf is a @uv token
ok   state.registered is true
ok   POST without x-csrf-token -> 403 csrf
ok   POST with a wrong token -> 403 csrf
ok   POST text/plain -> 415 content-type
ok   POST of more than 4,096 bytes -> 413 too-large
ok   POST unparseable -> 400 bad-json
ok   POST /config with neither key -> 400 bad-json
ok   POST /add with a non-canonical id -> 400 bad-id
ok   POST /add with an id over 2^63-1 -> 400 bad-id
ok   POST /forget with a bad ship -> 400 bad-ship
ok   POST /recheck for an unknown ship -> 200 ok
ok   POST /accept for an unknown ship -> 200 ok
ok   POST /forget for an unknown ship -> 200 ok
ok   POST /unblock for an unknown ship -> 200 ok
ok   GET /api/nothing -> 404
ok   GET /api/config -> 405
ok   POST /api/state -> 405
ok   POST /config changes strict and refresh
ok   refresh is clamped to one hour
ok   settings restored
all checks passed
```

### 5.5 Docket

```
GET /~/scry/docket/charges.json -> 200
desks with a tile: ['drive', 'groups', 'grubbery', 'gw-btc', 'jars', 'landscape', 'trill', 'trunk', 'webterm', 'x']
x: {"image": null, "title": "X", "license": "MIT", "version": "0.1.0", "website": "https://github.com/hanfel-dovned/X-Groundwire", "href": {"site": "/apps/x"}, "chad": {"site": null}, "color": "0x0", "info": "Groundwire comets bac …
```

The tile's charge exists with `href.site = /apps/x`. The tile was not looked at in a browser.

### 5.6 The mock X, the `sap` gate on pokes, and one full verification through Jael

The mock is the repository's own: `./xgw mock serve --dir $WORK/mockx --port 18787`, holding
`vectors/fixtures/root.json` as `2000000000000000000.json` and `spawn.json` as `2000000000000000111.json`
(later also `rekey`, `breach` and `spawn-replied`). The identity is the one of `vectors.json`.

A `%jael-writ` typed at the dojo is ignored. The same claim given to JAEL as a `%writ` task makes Jael poke the
agent itself (`sap.bowl == /jael`): the agent fetches tip and root from the mock, gives its `%verdict`, and Jael
has the point (`/lyfe` goes from `~` to `[~ 1]`). The record is `attested`, source `packet`.

```
## test mode, then the sap gate and one full packet-path verification
$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%api-base 'http://127.0.0.1:18787']))
(pure:m !>((en:json:html (pairs:enjs:format ~[['test' (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))) %test)] ['base' (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot % …
{"test":true,"base":"http://127.0.0.1:18787"}

$ shiptest show .^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud)
~

# a %jael-writ typed at the dojo (sap = /gall/dojo): must be ignored
$ shiptest dojo :x &noun [%jael-writ %x ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6 …
x: ignored a %noun poke: jael poke that is not from jael

$ shiptest eval (pure:m !>((en:json:html (pairs:enjs:format ~[['busy' (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))) %busy)] ['ids' (~(got by ((om:dejs:format same) .^(json %gx /(scot %p …
{"busy":{"jobs":0,"queued":0},"ids":[]}

$ shiptest show .^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud)
~

# the same writ handed to JAEL (|pass a %writ task): jael pokes the agent itself, sap = /jael
$ shiptest dojo |pass [%j %writ %x ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0 …

$ shiptest show .^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud)
[~ 1]

$ shiptest show .^((unit @ud) %j /(scot %p our)/ryft/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud)
[~ 0]

$ shiptest eval (pure:m !>((en:json:html .^(json %gx /(scot %p our)/x/(scot %da now)/peer/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud/json))))
{"status":"verified","nym":".resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine","x":{"name":"Alice","handle":"alice","id":"42"},"checked":1796248418,"source":"packet","root":"2000000000000000000","due":1796336516,"tip":"2000000000000000111","strikes":0,"fief":null,"loose":false,"life":1,"accepted":false,"replies":0,"ship":"~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud","checking":false,"attested":true,"rival":null,"first":1796248418,"rift":0,"why":null,"chain":["2000000000000000111"]}
```

```
mock-x: "GET /tweet-result?id=2000000000000000111&token=a HTTP/1.1" 200 -
mock-x: "GET /tweet-result?id=2000000000000000000&token=a HTTP/1.1" 200 -
```
On a FAKE ship Jael's `/ryft` answers `[~ 0]` for every ship, so the `[~ 0]` above is not evidence; `/lyfe` reads
Jael's point table and is. `/deed` and `/pynt` are synthetic or blocking on a fake ship, so the stored pass
itself was not read back from Jael.

### 5.7 Operator add-by-URL at life 3 (`%ruin` then `%verdict`), a replayed old writ, forget

```
## operator add-by-URL of the life-3 tip (%spawn, %rekey, %breach): a rift increase from a non-packet job, so %ruin then %verdict
$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%add 2.000.000.000.000.000.333 |]))
;<  ~  bind:m  (sleep ~s4)
(pure:m !>((en:json:html .^(json %gx /(scot %p our)/x/(scot %da now)/add/'2000000000000000333'/json))))
STRAND FAILED: strand failed: %thread-fail 

$ shiptest show .^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud)
[~ 3]

$ shiptest eval (pure:m !>((en:json:html .^(json %gx /(scot %p our)/x/(scot %da now)/peer/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud/json))))
{"status":"verified","nym":".resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine","x":{"name":"Alice","handle":"alice","id":"42"},"checked":1796248462,"source":"manual","root":"2000000000000000000","due":1796336560,"tip":"2000000000000000333","strikes":0,"fief":"203.0.113.7:31337","loose":false,"life":3,"accepted":false,"replies":0,"ship":"~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud","checking":false,"attested":false,"rival":null,"first":1796248418,"rift":1,"why":null,"chain":["2000000000000000111","2000000000000000222","20000000000000

$ shiptest eval (pure:m !>((en:json:html .^(json %gx /(scot %p our)/x/(scot %da now)/add/(scot %ud 2.000.000.000.000.000.333)/json))))
{"state":"verified","tip":"2000000000000000333","ship":"~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud","at":1796248462,"why":null}

$ shiptest eval (pure:m !>((en:json:html .^(json %gx /(scot %p our)/x/(scot %da now)/own/json))))
{"x":false,"match":null,"state":"none","jael_rift":null,"life":null,"replies":null,"ship":"~nec","rift":null,"jael_life":null,"why":null}

# V3 live: the old life-1 attestation again, through jael -> refused (%old at admission: replayed attestation), jael's life stays 3
$ shiptest dojo |pass [%j %writ %x ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud 0xde0.b6b3.a764.0037.ef05.b59d.3b20.0003.b037.8e19.80b5.713a.8688.51bf.2ac7.02a0.8925.4ca8.0114.dcdf.d65b.3d35.3139.6ea5.fd12.30ab.6a7b.0 …

$ shiptest show .^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud)
[~ 3]

$ shiptest eval (pure:m !>((en:json:html (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))) %cold))))
[]

# withdrawal: operator forget -> %stale-notice -> jael drops the point
$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%forget ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud]))
(pure:m !>(.^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud)))

$ shiptest show .^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud)
~

$ shiptest eval (pure:m !>((en:json:html (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot %da now)/peer/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud/json))) %status))))
"forgot"
```

Two of the commands above were mistyped, not the agent: the first strand's read-back used a quoted cord as a
path element and failed after its poke had been delivered (the next commands read the same record), and the
`forget` strand returned a noun that the tool of the time could not print (it printed a Python traceback, left
out here; the following two commands show the effect).
The life-3 chain has rift 1 and the job is not packet-sourced, so the agent emits `%ruin` and then the verdict
(V10); Jael took both and Ames printed `ames: lamp ~nacmev-…-ricmud static ip .203.0.113.7 port 31337` for the
fief. The old life-1 claim, sent again through Jael, changes nothing (A7: no fetch, no cold entry). `forget`
gives the `%stale-notice` and Jael drops the point.

### 5.8 The UI and the CLI against the running agent

```
## re-install after forget (operator recheck), a failing add, then the UI against the real state JSON
$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%recheck ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud]))
;<  ~  bind:m  (poke-our %x %noun !>([%add 5 |]))
;<  ~  bind:m  (sleep ~s5)
(pure:m !>((en:json:html .^(json %gx /(scot %p our)/x/(scot %da now)/add/(scot %ud 5)/json))))
STRAND FAILED: strand failed: %thread-fail 

$ shiptest show .^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud)
[~ 3]

LIVE OK: 1 peers, 2 add-log entries, 0 cold entries rendered
## the real CLI against the live agent (a harness identity whose pier is the fake ship)
$ xgw status
~nec  stage installed  running
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "xgw status", "human_action": null, "error": null, "who": "~nec", "nym": "", "life": 1, "rift": 0, "mock": true, "running": true, "breach_pending": false, "state": {"registered": true, "strict": false, "test": true, "halt": null, "busy": {"jobs": 0, "queued": 0}, "own": {"x": false, "match": null, "state": "none", "jael_rift": null, "life": null, "replies": null, "ship": "~nec", "rift": null, "jael_life": null, "why": null}, "peers": 1, "loose": []}}
[exit 0]

$ xgw url
http://localhost:18411/apps/x
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "the human opens the URL and logs in with the code from `xgw code`", "human_action": null, "error": null, "url": "http://localhost:18411/apps/x"}
[exit 0]

$ xgw peers
~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud  verified
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "", "human_action": null, "error": null, "peers": [{"ship": "~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud", "nym": ".resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine", "status": "verified", "attested": false, "accepted": false, "loose": false, "source": "manual", "replies": 0, "life": 3, "rift": 1, "why": null, "tip": "2000000000000000333"}], "strict": false}
[exit 0]

$ xgw forget ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "", "human_action": null, "error": null, "peer": {"ship": "~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud", "nym": ".resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine", "status": "forgot", "attested": false, "accepted": false, "loose": false, "source": "manual", "replies": 0, "life": 3, "rift": 1, "why": null, "tip": "2000000000000000333"}}
[exit 0]

$ xgw add-peer https://x.com/alice/status/2000000000000000333
added ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "xgw hi ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud", "human_action": null, "error": null, "ship": "~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud", "why": null, "loose": false}
[exit 0]

$ xgw recheck ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "xgw peers", "human_action": null, "error": null, "peer": {"ship": "~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud", "nym": ".resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine", "status": "verified", "attested": false, "accepted": false, "loose": false, "source": "manual", "replies": 0, "life": 3, "rift": 1, "why": null, "tip": "2000000000000000333"}}
[exit 0]

$ xgw accept ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "", "human_action": null, "error": null, "peer": {"ship": "~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud", "nym": ".resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine", "status": "verified", "attested": false, "accepted": false, "loose": false, "source": "manual", "replies": 0, "life": 3, "rift": 1, "why": null, "tip": "2000000000000000333"}}
[exit 0]

$ xgw strict on
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "", "human_action": null, "error": null, "strict": true}
[exit 0]

$ xgw strict off
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "", "human_action": null, "error": null, "strict": false}
[exit 0]

$ xgw add-peer 7
error: the peer's thread did not verify: gone
XGW-RESULT {"ok": false, "stage": "installed", "next_step": "check that the URL is the peer's newest event post", "human_action": null, "error": "the peer's thread did not verify: gone", "why": "gone", "ship": null}
[exit 1]

$ xgw code
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "", "human_action": "run `./xgw code` yourself, in your own terminal: the login code is a secret and is only shown to a person", "error": null, "url": "http://localhost:18411/apps/x"}
[exit 3]
```

The strand at the top failed AFTER delivering both pokes: its read-back scried with a `now` bound before the
`sleep`, which Gall refuses. A mistake in the test command; the `LIVE OK` line and the CLI output show both pokes took effect.
`node tools/ui-mock/smoke.js --live` runs `desk/app/x/app.js` in a fake DOM over the state object the real agent
served (`tools/httpcheck.py --dump-state`). The CLI block uses a harness identity directory whose `pier` is a
link to the fake ship; `xgw code` refuses to print the code to a pipe (exit 3), as designed.

### 5.9 `%jael-anew`, nuke and revive

```
## %jael-anew through jael on a ship whose pass is not %x: nothing given, no crash
$ shiptest dojo |pass [%j %anew %x] --settle 5

## |nuke then |revive: +on-init again; jael already has the domain, the repeated %anex restores the watch
$ shiptest dojo |nuke %x --settle 4

$ shiptest dojo y --settle 8
gall: nuking %x

$ shiptest show .^(? %gu /(scot %p our)/x/(scot %da now)/$)
%.n

$ shiptest dojo |revive %x --settle 12
gall: unnuking %x
eyre: replacing existing binding at /apps/x
gall: booted %x

$ shiptest show [running=.^(? %gu /(scot %p our)/x/(scot %da now)/$) registered=.^(? %gx /(scot %p our)/x/(scot %da now)/registered/noun)]
[running=%.y registered=%.y]

$ shiptest eval (pure:m !>((en:json:html .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))))
{"strict":false,"own":{"x":false,"match":null,"state":"none","jael_rift":null,"life":null,"replies":null,"ship":"~nec","rift":null,"jael_life":null,"why":null},"busy":{"jobs":0,"queued":0},"our":"~nec","adds":[],"refresh":86400,"registered":true,"ids":[],"halt":null,"now":1796249030,"cold":[],"test":false,"base":"","block":[]}

$ shiptest show .^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud)
[~ 3]
```

While the agent was nuked Gall QUEUED Jael's re-watch (`gall: not running %x yet, got %watch`); on revive that
watch was delivered and `+on-init`'s `%anex` caused a second one, so the agent then has two `/writs`
subscribers from Jael (last block of 5.11). Every fact is given to both; Jael applies the same point twice.
The agent's records are gone after a nuke (SPEC 7) while Jael still holds the point.

### 5.10 A dead endpoint, then a strike

```
## a dead endpoint (nothing listens on 18788): real Iris failure shape -> 3 attempts -> %unreachable; bucket spent 3; breaker untouched
$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%api-base 'http://127.0.0.1:18788']))
poked

$ shiptest eval (pure:m !>((en:json:html .^(json %gx /(scot %p our)/x/(scot %da now)/add/(scot %ud 2.000.000.000.000.000.333)/json))))
{"state":"failed","tip":"2000000000000000333","ship":null,"at":1796249062,"why":"unreachable"}

$ shiptest eval (pure:m !>((en:json:html (pairs:enjs:format ~[['busy' (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))) %busy)] ['halt' (~(got by ((om:dejs:format same) .^(json %gx /(scot % …
{"busy":{"jobs":0,"queued":0},"halt":null}

$ shiptest dojo :x +dbug [%state %bucket] --settle 5

$ shiptest dojo :x +dbug [%state %bad] --settle 5

## back to the mock: the same add now verifies (a fresh record, operator source; jael already holds life 3, so this is V6 with the same life -> a new verdict)
$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%api-base 'http://127.0.0.1:18787']))
poked

$ shiptest eval (pure:m !>((en:json:html .^(json %gx /(scot %p our)/x/(scot %da now)/add/(scot %ud 2.000.000.000.000.000.333)/json))))
{"state":"verified","tip":"2000000000000000333","ship":"~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud","at":1796249079,"why":null}

## strike: the pinned tip becomes a tombstone; an operator recheck sees %gone, fetches the canary (post 20), counts ONE strike; a second recheck inside the hour does not count; nothing is withdrawn
$ agent scry /x/peer/<who>/json (selected keys)
{"status": "verified", "life": 3, "rift": 1, "strikes": 0, "why": null, "source": "manual", "attested": false, "checking": false}
$ xgw mock tombstone 2000000000000000333 --dir <mock dir>
XGW-RESULT {"ok": true, "stage": "mock", "next_step": "", "human_action": null, "error": null, "id": "2000000000000000333"}
$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%recheck ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud]))
poked

$ agent scry /x/peer/<who>/json (selected keys)
{"status": "verified", "life": 3, "rift": 1, "strikes": 1, "why": "gone", "source": "manual", "attested": false, "checking": false}

$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%recheck ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud]))
poked

$ agent scry /x/peer/<who>/json (selected keys)
{"status": "verified", "life": 3, "rift": 1, "strikes": 1, "why": "gone", "source": "manual", "attested": false, "checking": false}

$ shiptest show .^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud)
[~ 3]

# mock X requests during the two rechecks:
mock-x: "GET /tweet-result?id=2000000000000000333&token=a HTTP/1.1" 200 -
mock-x: "GET /tweet-result?id=20&token=a HTTP/1.1" 200 -
mock-x: "GET /tweet-result?id=2000000000000000333&token=a HTTP/1.1" 200 -
mock-x: "GET /tweet-result?id=20&token=a HTTP/1.1" 200 -

## the post is back: a recheck verifies and clears the strike
$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%recheck ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud]))
poked

$ agent scry /x/peer/<who>/json (selected keys)
{"status": "verified", "life": 3, "rift": 1, "strikes": 0, "why": null, "source": "manual", "attested": false, "checking": false}
```

Three attempts against a closed port end `%unreachable` with 3 tokens spent and the breaker counter at 0 (a
transport failure never fetches the canary). A tombstoned pinned tip makes a non-packet job fetch the canary
(post 20) and count one strike; the second recheck, seconds later, fetches again but counts nothing (strikes
are an hour apart); nothing is withdrawn; a valid re-walk clears it.

### 5.11 Coexistence with `%gw-btc`

```
## coexistence: %gw-btc (the pill's own pki-domain agent) runs on the same ship and holds jael's /writs watch too
$ shiptest show =/(s .^([wex=boat:gall sup=bitt:gall] %gx /(scot %p our)/gw-btc/(scot %da now)/dbug/subscriptions/noun) (turn ~(tap by sup.s) |=([d=duct w=ship p=path] [(snag 0 d) w p])))
~[[[i=~.jael t=/gw-btc/writs] ~nec /writs]]

$ shiptest show =/(s .^([wex=boat:gall sup=bitt:gall] %gx /(scot %p our)/x/(scot %da now)/dbug/subscriptions/noun) (turn ~(tap by sup.s) |=([d=duct w=ship p=path] [(snag 0 d) w p])))
~[[[i=~.jael t=/x/writs] ~nec /writs] [[i=~.jael t=/x/writs] ~nec /writs]]
```

## 6. Not verified

- **Anything on a real comet**: `xgw boot` (`-k` feed, loopback lamp stub), `xgw wait`, `xgw install-desk` end to
  end, the own-ship chain (`/deed` and `/vein` scries, `own.match`), `%anew-response` given by a comet.
  `tools/e2e-local.sh` (two mock comets, `xgw hi` both ways) has still never been run.
- **Ames**: that a verdict promotes an alien peer and that two %x comets exchange packets; the effect of
  `%ruin` + `%verdict` on flows. Only Jael's side was observed.
- **The real X endpoint**: no request was sent to it. Redirect handling (`redirects 0`) and a status-5xx or 429
  answer were not produced live (the mock gives 200, 400 and 404 only); those paths are unit-tested.
- **A browser**: the page was fetched and `app.js` was run under Node against the live state; it was not opened
  in a browser against the real agent, and the docket tile was not clicked.
- **`xgw install-desk` re-run on a ship that already holds the identical tree** with no memory of it in
  `state.json`: Clay moves no revision for an unchanged tree, so step 4 would wait and then report a refused
  commit. Not reachable in the normal flow (the first commit always differs from the `%base` copy).
- `xgw hi`, `xgw breach`, `xgw setup` (the download was done with `gh`, the checksum compared by hand), Linux.

## 7. Re-run after the root-word rule and the blank-line layout (same day, same fake ship)

SPEC 3.1 changed (the root text must BE the word `groundwire`, not contain it) and tooling now emits the event text
with one blank line between its three lines (SPEC 3.3; the verifier is unchanged there). Vectors, fixtures and the
three generated Hoon test files were regenerated (`tools/gen/README.md`). The numbers in sections 1 to 5 are those
of the earlier run; mutation 2 of section 3 names a source line that no longer exists. This run:

```
$ make test
Ran 141 tests in 74.664s
OK (skipped=1)
evalcheck: [total=317 failed=<||>]
$ make dist && shiptest commit
committed 53 files from ./dist-x: %x revision 20 -> 21
$ shiptest test
  /tests/app/x                   17 OK   0 FAILED   0 CRASHED
  /tests/kernel                   9 OK   0 FAILED   0 CRASHED
  /tests/lib/x-codec             26 OK   0 FAILED   0 CRASHED
  /tests/lib/x-core              33 OK   0 FAILED   0 CRASHED
  /tests/lib/x-json              10 OK   0 FAILED   0 CRASHED
  /tests/lib/x-post              25 OK   0 FAILED   0 CRASHED
  /tests/lib/x-verify            12 OK   0 FAILED   0 CRASHED
7 files built, 132 arms run: 132 OK, 0 FAILED, 0 CRASHED, 0 files did not build; thread ok=y
```
(Revision 19 -> 20 was a first commit whose generated `tests/lib/x-post.hoon` did not build: a cord escape
written as a NUL byte by the generator. The tally said so: `1 files did not build; thread ok=n`. Fixed in the
generator, regenerated, committed as 21.)

Teeth for the root rule, on a COPY of `dist-x/` (revision 21 -> 22), then the real tree again (22 -> 23, 132 OK):

```
=== lib/x-post.hoon: '=("groundwire" (cass (flop (strip (flop (strip (trip txt)))))))' -> '?=(^ (find "groundwire" (cass (trip txt))))'   (the old "contains" rule)
    FAILED        /tests/lib/x-verify/test-walk
    FAILED        /tests/lib/x-post/test-teeth-has-groundwire
    FAILED        /tests/lib/x-post/test-root-is-the-one-word
    FAILED        /tests/lib/x-post/test-has-groundwire
    7 files built, 132 arms run: 128 OK, 4 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
```

Both layouts: `test-event-layouts` (Hoon) and `test_both_layouts_are_the_same_event`,
`test_the_single_newline_layout_still_verifies` (Python) prove that `<op> LF <nym> LF <data>` and
`<op> LF LF <nym> LF LF <data>` parse to the same event; walk scenarios `spawn-single-newline-ok` and
`spawn-crlf-blank-lines-ok` give the proof of `life1-claim-ok` in both implementations.

The real X endpoint, read-only (two GETs through `xapi.fetch`, no state touched): the thread with root
`2128253693925679200` and `%spawn` reply `2128254102027239658` verifies under the new Python verifier
(`verify_chain`, no claim, strict off): the root text is exactly `groundwire`; the reply is in the
single-newline layout (193 characters). Its tip has one reply, so strict mode answers `unsettled`, as before.

## 8. Run it again

```
make dist && make test                                   # no ship needed
python3 tools/shiptest.py --pier $PIER up
python3 tools/shiptest.py --pier $PIER commit            # prints the revision change, or says the commit was refused
python3 tools/shiptest.py --pier $PIER --session xgw-nec test
python3 tools/shiptest.py --pier $PIER --session xgw-nec test /=x=/tests/kernel
python3 tools/httpcheck.py --pier $PIER
```
Never point these at a ship you care about, and never at a shared one.
