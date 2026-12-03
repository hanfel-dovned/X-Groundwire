# TESTING — what was run, how, and what came out

Everything below was run on 2026-12-02 on macOS aarch64 against the **Groundwire release**
`groundwire-alpha-2026.12.1` (`gw-vere` 4.6, `gw-base.pill`, zuse 408), on a throwaway FAKE ship (`~nec`, `-F`,
`-L`), never on a real comet and never against the real X endpoint. No secret appears here; the fake ship's web
login code was read by a script and never printed.

`$REL` is the directory the release tarball was unpacked into, `$PIER` the fake ship's pier, `$WORK` a scratch
directory. Every command is run from the repository root.

## 0. After the fork-rule change (SPEC Appendix E): the run without a ship

**Sections 1 to 8 below are the run of the FIRST release.** They mention `strict`, `loose`, `accept` and
`unsettled`, which no longer exist, and their counts (129 Hoon arms, 136 Python tests, 270 eval checks, 30 HTTP
checks) are that release's. They are kept as the record of what was seen on a ship then. **The change was then
run on the ship: section 9** (the build under Clay, `-test /=x=/tests`, the migration of the running agent's
state, fork switches against Jael and Ames, and a runtime crash that run found and the rule that avoids it).
The table below is the earlier run WITHOUT a ship; its arm counts are those of that moment (section 9 has the
final ones).

What was run for this change without a ship, on macOS aarch64, twice: with a stock `urbit eval` (zuse 408) and
with the release's own `gw-vere eval`. `XGW_EVAL` pointed at the binary and `XGW_HOME` at a scratch directory, so
no real identity's home was read.

| what | result |
|---|---|
| `python3 tools/gen_vectors.py` | `11 files match (90 walk scenarios, 74 fetch cases)`; `vectors.json` also has 22 `fork` cases |
| `make check-fix`; `make dist` into a scratch directory | pass; 54 files, 22 vendored files match `vendor/PINS` |
| `tools/evalcheck.py --core` | `[total=349 failed=<||>] (with x-core)`: every vector against the Hoon libraries, `lib/x-core` compiled on top |
| Python, `make test-py` | **145 tests OK** (1 skipped: the opt-in real-star mining test, `XGW_SLOW=1`) |
| Hoon test arms, each file bundled with its libraries and run under `eval` | `tests/lib/x-codec` 26, `x-post` 26, `x-verify` 21, `x-json` 13, `x-core` 41, `tests/app/x` 21 (the real agent through `lib/test-agent`): **148 arms, 0 failed** on both binaries. `tests/kernel` (9 arms) builds only on a ship |
| teeth | 72 single-edit mutations of `lib/x-verify`, `lib/x-core`, `lib/x-json` and `app/x` (the fork comparison, the `%ruin` card and its order, each field the migration keeps, each removed key and route): every one makes at least one arm fail |
| the migration against the first release's own agent | under `eval`: the first release's agent (`git show c037a69:desk/...`) was initialised, verified a tip that had a reply (a `loose` record), was set `strict`, given a block, four jobs in flight and one queued, and saved; this version's `+on-load` took THAT vase (its type is the old build's) and kept every job, the queue entry, the record with its pin, and every other field; cards `%connect`, `%anex` |

How the eval runs are made: `tools/evalcheck.py` for the vectors; for the test arms, the file's `/-` `/+` `/*`
lines are stripped, its libraries are chained in front with `=>`, and every `++test-*` arm is evaluated under
`mule` (the same method as the first release's development; it type-checks every arm against the binary's
kernel). What it cannot show - anything that needs Clay, Gall, Jael or Ames - is section 9.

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

## 9. 2026-12-02: the fork-rule change (SPEC Appendix E), on the fake ship

Same release, same fake `~nec`, same tools as sections 1 to 8; every xgw command ran with `XGW_HOME` set to a
scratch directory. The ship was the one sections 1 to 8 left behind: desk `%x` at revision 23, which is exactly
the first release's tree (`make dist` in a `git worktree` of `c037a69` gives the tree digest that
`shiptest commit` had recorded for revision 23), with that agent's state.

The mock X (`./xgw mock serve --dir $WORK/mockx --port 18787`) held three test identities:
- **A**, the identity of `vectors.json` (`~nacmev-…-ricmud`, author 42): root `2000000000000000000`; `%spawn`
  `…111`, `%rekey` `…222`, `%breach` `…333` (life 3, rift 1, fief `203.0.113.7:31337`); and the fixture
  `spawn-early`, id `…055`: an EARLIER `%spawn` reply to the root with the same signing key and another
  messaging key. So A has a fork at event 1: `[…055]` (earlier, life 1) against `[…111 …222 …333]`.
- **B** (`~tadlut-…-hapsev`, author 77, root `2100000000000000000`, display name `Bob ☕ <img src=x
  onerror=alert(1)>`), written by a scratch script from public seed labels with the repository's own
  `tools/xgw` codec: `b1` `…111` (`%spawn`); two `%rekey` replies to `b1`: `b2e` `…200` (no fief) and `b2l`
  `…222` (fief `203.0.113.9:4000`); `b3` `…333` (`%breach` under `b2e`, the same fief); `b3l` `…444`
  (`%breach` under `b2l`, no fief); two `%rekey` replies to `b3`: `b4e` `…600` (no fief) and `b4l` `…650`
  (fief `203.0.113.10:4001`); `b5` `…700` (`%breach` under `b4e`, no fief); and `…555`, a reply to `b3` by
  ANOTHER account (author 78) carrying a valid event text.
- **C** (`~mitwyt-…-lodryx`): a second `%spawn` reply (`…150`) to B's root with a DIFFERENT signing key.

Below, a block headed `$ agent /x/peer/<ship>`, `$ jael /lyfe/…`, `$ jael /puby/<ship>/<life>`,
`$ jael /fief`, `$ ames /peers/<ship>` is one helper that reads, in this order: the agent's record (selected
keys of the scry `/x/peer/<ship>/json`); Jael's `.^((unit @ud) %j /=lyfe=/<ship>)`; Jael's
`.^((unit [suite=@ud pass=@ux]) %j /=puby=/<ship>/<life>)` (the stored pass at that life: readable on a fake
ship, unlike `/deed` and `/pynt`); the ship's entry in Jael's `.^((map @p fief) %j /=fief=)`; and Ames' peer
state `.^(ship-state:ames %ax /=//=/peers/<ship>)` (life, rift, pass, sponsor, route, qos, the number of
send and receive flows). `$ |pass [%j %writ %x <ship> <pass X>]` is the dojo line that hands Jael a `%writ`
task (what Ames does with an attestation packet); Jael then pokes the agent with `sap.bowl == /jael`.
`$ :x &noun [%add <id>]` is the operator's add-by-URL poke followed by the add-log entry (`/x/add/<id>/json`).
Passes are cut after 13 groups: the tip id and the start of the messaging key are in that part.

### 9.1 Results in one table

| what | result |
|---|---|
| `make dist` | 54 files; `verify-vendor` 22 files match `vendor/PINS`; `gen_vectors.py` `11 files match (90 walk scenarios, 74 fetch cases)`; `make check-fix` passes |
| commit of the new tree over the first release's running agent | taken: revision 23 -> 24, `gall: bumped %x`, no `%load-failed` |
| build on the release kernel | `sur/x`, the five libraries, `app/x`, all seven test files: at the first commit |
| Hoon tests, `-test /=x=/tests` | **160 arms: 160 OK, 0 FAILED, 0 CRASHED**, 7 files built, `ok=%.y` (final tree, revision 39) |
| teeth | 10 single-line mutations of the fork logic, the fief rule and the migration: each makes at least one arm FAIL, none crashes, none fails to build |
| Python, `make test` | **145 tests OK** (1 skipped: the opt-in real-star mining test); `evalcheck: [total=349 failed=<||>]`, and `--core`: the same `(with x-core)` |
| `tools/httpcheck.py` | 33 checks, all pass |
| `node tools/ui-mock/smoke.js` | `ALL OK`; `--live` on the running agent's state: `LIVE OK: 3 peers, 9 add-log entries, 1 cold entries rendered` |
| migration state 0 -> state 1, live | every record with its pin, the blocklist, add log, bucket, CSRF token, refresh interval, test mode, the armed timer and the job counter kept; `strict`, `loose`, `accepted` gone; the `%unsettled` cold entry dropped; Jael's watch and points untouched (9.2) |
| fork rule, live | later branch first then earlier: the pin is replaced and Jael AND Ames hold the winner's pass at its (lower or equal) life; later branch again: ignored `%conflict`; prefix update; stale prefix; foreign author's reply: nothing (9.3) |
| **found**: the release runtime dies when a fief is withdrawn | twice on this agent before the fix, once on the first release's own agent; fixed on the %x side (SPEC 6.4), shown live (9.4) |

Hoon arms per file: `tests/app/x` 22, `tests/kernel` 10, `tests/lib/x-codec` 26, `x-core` 42, `x-json` 13,
`x-post` 26, `x-verify` 21.

### 9.2 The migration, live

The first release's agent was first given state through the mock and through Jael: A re-added by URL; C
installed from a `%writ` over a tip with one reply (a `loose` record); `strict` switched ON; B's `%writ` over a
tip with three replies refused (a cold entry `%unsettled`); one ship blocked; the refresh interval set to two
days. (One mistyped command, which did not parse and did nothing, is left out.)

```
## baseline agent (c037a69, %x revision 23): give it state
$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%recheck ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud]))
;<  ~  bind:m  (sleep ~s4)
(pure:m !>('poked'))
poked

$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%accept ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud]))
;<  ~  bind:m  (sleep ~s4)
(pure:m !>('poked'))
poked

$ shiptest eval (pure:m !>((en:json:html .^(json %gx /(scot %p our)/x/(scot %da now)/peer/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud/json))))
{"status":"verified","nym":".resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine","x":{"name":"Alice","handle":"alice","id":"42"},"checked":1796255662,"source":"manual","root":"2000000000000000000","due":1796343760,"tip":"2000000000000000333","strikes":0,"fief":"203.0.113.7:31337","loose":false,"life":3,"accepted":false,"replies":2,"ship":"~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud","checking":false,"attested":false,"rival":null,"first":1796249079,"rift":1,"why":null,"chain":["2000000000000000111","2000000000000000222","2000000000000000333"]}

$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%forget ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud]))
;<  ~  bind:m  (poke-our %x %noun !>([%add 2.000.000.000.000.000.333 |]))
;<  ~  bind:m  (sleep ~s5)
;<  ~  bind:m  (poke-our %x %noun !>([%accept ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud]))
(pure:m !>('poked'))
poked

$ shiptest dojo |pass [%j %writ %x ~mitwyt-rilwel-lagrus-tilper--nibwes-rivnel-paslyt-lodryx 0xe92.596f.d629.004b.7492.cb7e.b148.0003.b037.8e19.802e.f296.82fc.…] --settle 6

$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%strict &]))
(pure:m !>('strict on'))
strict on

$ shiptest dojo |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev 0xe92.596f.d629.0037.f492.cb7e.b148.0003.b037.8e19.805b.2a08.8138.…] --settle 6

$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%block ~doprut-posfel-bildeb-lagmun--doprut-posfel-bildeb-molmep]))
;<  ~  bind:m  (poke-our %x %noun !>([%refresh 172.800]))
(pure:m !>('poked'))
poked

$ shiptest eval (pure:m !>((en:json:html .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))))
{"strict":true,"own":{"x":false,"match":null,"state":"none","jael_rift":null,"life":null,"replies":null,"ship":"~nec","rift":null,"jael_life":null,"why":null},"busy":{"jobs":0,"queued":0},"our":"~nec","adds":[{"state":"verified","tip":"2000000000000000333","ship":"~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud","at":1796255691,"why":null},{"state":"verified","tip":"2000000000000000333","ship":"~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud","at":1796249079,"why":null},{"state":"failed","tip":"2000000000000000333","ship":null,"at":1796249062,"why":"unreachable"}],"refresh":172800,"registered":true,"ids":[{"status":"verified","nym":".rebrand.transcribe.canal.invert.unveils.absolves.bizarre.equate.vaccine.aflame.betray.bespoke","x":{"name":"Bob ☕ <img src=x onerror=alert(1)>","handle":"bob_x","id":"77"},"checked":1796255696,"source":"packet","root":"2100000000000000000","due":1796344964,"tip":"2100000000000000150","strikes":0,"fief":null,"loose":true,"life":1,"accepted":false,"replies":1,"ship":"~mitwyt-rilwel-lagrus-tilper--nibwes-rivnel-paslyt-lodryx","checking":false,"attested":true,"rival":null,"first":1796255696,"rift":0,"why":null,"chain":["2100000000000000150"]},{"status":"verified","nym":".resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine","x":{"name":"Alice","handle":"alice","id":"42"},"checked":1796255691,"source":"manual","root":"2000000000000000000","due":1796343789,"tip":"2000000000000000333","strikes":0,"fief":"203.0.113.7:31337","loose":false,"life":3,"accepted":false,"replies":2,"ship":"~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud","checking":false,"attested":false,"rival":null,"first":1796249079,"rift":1,"why":null,"chain":["2000000000000000111","2000000000000000222","2000000000000000333"]}],"halt":null,"now":1796255723,"cold":[{"tip":"2100000000000000111","ship":"~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev","tries":1,"until":1796255822,"why":"unsettled"}],"test":true,"base":"http://127.0.0.1:18787","block":["~doprut-posfel-bildeb-lagmun--doprut-posfel-bildeb-molmep"]}

$ shiptest show [a=.^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud) c=.^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~mitwyt-rilwel-lagrus-tilper--nibwes-rivnel-paslyt-lodryx)]
[a=[~ 3] c=[~ 1]]

$ shiptest show .^((unit [suite=@ud pass=@ux]) %j /(scot %p our)/puby/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud/3)
[ ~
  [ suite=2
      pass
    0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.…
  ]
]

$ shiptest show .^((unit [suite=@ud pass=@ux]) %j /(scot %p our)/puby/(scot %da now)/~mitwyt-rilwel-lagrus-tilper--nibwes-rivnel-paslyt-lodryx/1)
[ ~
  [ suite=2
      pass
    0xe92.596f.d629.004b.7492.cb7e.b148.0003.b037.8e19.802e.f296.82fc.…
  ]
]

$ shiptest dojo :x +dbug [%state '[next=next csrf=csrf bucket=bucket bad=bad tick=tick mine=mine queue=queue jobs=jobs]'] --settle 5
>   [next=13 csrf=0v… bucket=[tokens=58 at=~2026.12.02..23.55.02..c432] bad=0 tick=[~ ~2026.12.04..00.23.09..7867] mine=~ queue=~ jobs={}]

$ shiptest show ud:.^(cass:clay %cw /(scot %p our)/x/(scot %da now))
23
```

The pier was then stopped (Ctrl-D), copied (the copy is used in 9.4), and started again. `make dist` of the new
tree, and the commit, which runs the new `+on-load` on the old agent's state:

```
## the NEW tree over the baseline agent's state-0: the commit is the migration
$ shiptest commit
committed 54 files from ./dist-x: %x revision 23 -> 24

$ shiptest show [running=.^(? %gu /(scot %p our)/x/(scot %da now)/$) registered=.^(? %gx /(scot %p our)/x/(scot %da now)/registered/noun)]
[running=%.y registered=%.y]

$ shiptest eval (pure:m !>((en:json:html .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))))
{"own":{"nym":null,"x":false,"match":null,"checked":null,"name":null,"author":null,"state":"none","root":null,"jael_rift":null,"tip":null,"handle":null,"events":null,"fief":null,"life":null,"replies":null,"ship":"~nec","created":null,"rift":null,"jael_life":null,"why":null},"busy":{"jobs":0,"queued":0},"our":"~nec","bad":0,"bucket":{"tokens":60,"cap":60},"adds":[{"state":"verified","tip":"2000000000000000333","ship":"~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud","at":1796255691,"why":null},{"state":"verified","tip":"2000000000000000333","ship":"~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud","at":1796249079,"why":null},{"state":"failed","tip":"2000000000000000333","ship":null,"at":1796249062,"why":"unreachable"}],"refresh":172800,"registered":true,"ids":[{"tried":1796255696,"status":"verified","nym":".rebrand.transcribe.canal.invert.unveils.absolves.bizarre.equate.vaccine.aflame.betray.bespoke","checked":1796255696,"source":"packet","name":"Bob ☕ <img src=x onerror=alert(1)>","author":"77","root":"2100000000000000000","due":1796344964,"tip":"2100000000000000150","strikes":0,"handle":"bob_x","events":1,"fief":null,"life":1,"replies":1,"ship":"~mitwyt-rilwel-lagrus-tilper--nibwes-rivnel-paslyt-lodryx","checking":false,"created":null,"attested":true,"rival":null,"first":1796255696,"rift":0,"why":null,"chain":["2100000000000000150"]},{"tried":1796255691,"status":"verified","nym":".resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine","checked":1796255691,"source":"manual","name":"Alice","author":"42","root":"2000000000000000000","due":1796343789,"tip":"2000000000000000333","strikes":0,"handle":"alice","events":3,"fief":"203.0.113.7:31337","life":3,"replies":2,"ship":"~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud","checking":false,"created":null,"attested":false,"rival":null,"first":1796249079,"rift":1,"why":null,"chain":["2000000000000000111","2000000000000000222","2000000000000000333"]}],"halt":null,"now":1796255770,"cold":[],"test":true,"base":"http://127.0.0.1:18787","block":["~doprut-posfel-bildeb-lagmun--doprut-posfel-bildeb-molmep"]}

$ shiptest show [a=.^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud) c=.^((unit @ud) %j /(scot %p our)/lyfe/(scot %da now)/~mitwyt-rilwel-lagrus-tilper--nibwes-rivnel-paslyt-lodryx)]
[a=[~ 3] c=[~ 1]]

$ shiptest dojo :x +dbug [%state '[next=next csrf=csrf bucket=bucket bad=bad tick=tick mine=mine queue=queue jobs=jobs]'] --settle 5
>   [next=13 csrf=0v… bucket=[tokens=58 at=~2026.12.02..23.55.02..c432] bad=0 tick=[~ ~2026.12.04..00.23.09..7867] mine=~ queue=~ jobs={}]
```

`csrf` is cut here; the two values were the same token. The full state after the load (`:x +dbug [%state '-']`)
starts with `%1` and holds both records with every field of their proofs (pass, point, author, handle, name,
root, tip, chain, replies, edit deadline), `created=''`, `checked` and `tried` equal to the old `checked`, the
three add-log entries, the blocked ship, `refresh=~d2` and the base URL. Jael still watches (twice, as section
5.9 left it):

```
$ shiptest show =/(s .^([wex=boat:gall sup=bitt:gall] %gx /(scot %p our)/x/(scot %da now)/dbug/subscriptions/noun) (turn ~(tap by sup.s) |=([d=duct w=ship p=path] [(snag 0 d) w p])))
~[[[i=~.jael t=/x/writs] ~nec /writs] [[i=~.jael t=/x/writs] ~nec /writs]]
```

What changed between the two JSON documents above, and nothing else: the top-level `strict` is gone and
`bucket` and `bad` are there; each record lost `loose`, `accepted` and the nested `x` and gained flat `handle`,
`name`, `author`, `events`, `created` (null until its next check) and `tried`; `own` has its 20 keys; the cold
entry `unsettled` is gone. `ids[].first`, `checked`, `due`, `chain`, `tip`, `life`, `rift`, `source`,
`attested`, `strikes`, `rival`, `block`, `adds`, `refresh`, `test`, `base` are the same values. Jael's `/lyfe`
for A and C is unchanged (`[a=[~ 3] c=[~ 1]]`), the transcript has no `%load-failed` after the commit, and the
agent is running and registered. The Hoon arm `test-load-state-0-migrates` feeds `+on-load` a state-0 noun with
jobs in flight and a queue, which this live state did not have.

### 9.3 The fork rule, live, through the mock X and Jael

**Part I: by operator add, fork at event 1; the pinned later branch is longer and has the higher life and
rift.** A `|hi` first, so that Ames holds flows for the peer.

```
## FORK RULE, part I: operator adds, fork at event 1; the pinned LATER branch is longer and has the higher life
$ shiptest dojo |hi ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud --settle 6

$ agent /x/peer/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud (selected keys)
{"status": "verified", "source": "manual", "attested": false, "life": 3, "rift": 1, "tip": "2000000000000000333", "chain": ["2000000000000000111", "2000000000000000222", "2000000000000000333"], "rival": null, "fief": "203.0.113.7:31337", "replies": 2, "why": null, "handle": "alice", "name": "Alice", "created": null}
$ jael /lyfe/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
[~ 3]
$ jael /puby/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud/1
~
$ jael /puby/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud/3
[ ~ [ suite=2 pass 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.… ]]
$ ames /peers/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
[ life=3 rift=1 pass 0xde0.b6b3.a764.00a6.ef05.b59d.3b20.0003.b037.8e19.809c.7e19.ee3a.… sponsor=~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud route=[~ [direct=%.y lane=[%.y p=~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud]]] qos=%dead snd=2 rcv=0]
```

`[%add 2.000.000.000.000.000.055]` (the earlier branch) was then poked. The agent's event was the fork switch,
and the runtime died while applying its effects (9.4 has the stack and the cause: the winning branch states no
fief, and the old point had one). The event itself was committed; after a restart:

```
# the king died in that event (see the stack below); after a restart:
$ agent /x/peer/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud (selected keys)
{"status": "verified", "source": "manual", "attested": false, "life": 1, "rift": 0, "tip": "2000000000000000055", "chain": ["2000000000000000055"], "rival": "2000000000000000333", "fief": null, "replies": 0, "why": null, "handle": "alice", "name": "Alice", "created": "2026-11-30T10:05:23.000Z"}
$ jael /lyfe/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
[~ 1]
$ jael /puby/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud/1
[ ~ [ suite=2 pass 0xde0.b6b3.a764.001b.ef05.b59d.3b20.0003.b037.8e19.8075.e888.e4ff.… ]]
$ jael /puby/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud/3
~
$ ames /peers/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
[ life=1 rift=0 pass 0xde0.b6b3.a764.001b.ef05.b59d.3b20.0003.b037.8e19.8075.e888.e4ff.… sponsor=~ricmud route=[~ [direct=%.n lane=[%.y p=~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud]]] qos=%dead snd=2 rcv=0]

$ shiptest eval (pure:m !>((en:json:html .^(json %gx /(scot %p our)/x/(scot %da now)/add/(scot %ud 2.000.000.000.000.000.055)/json))))
{"state":"verified","tip":"2000000000000000055","ship":"~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud","at":1796255914,"why":null}
```

So `%ruin` then `%verdict` installed a point with a LOWER life (3 -> 1) and a LOWER rift (1 -> 0): Jael's
`/lyfe` is `[~ 1]`, `/puby/…/1` is the pass of `[…055]` (`vectors.json` `identity.fork.pass`), `/puby/…/3` is
gone, and Ames holds life 1, rift 0 and that pass. The record's `rival` is the replaced tip. Ames still has
its two flows (`snd=2`): on a fake ship `%ruin` reaches nobody (below).

From here on the agent carries the fix of 9.4. The later branch shown again, in both its forms, and the pinned
chain shown again:

```
## FORK RULE part I, continued (agent with the fix; A is pinned to the earlier branch [..055])
# the LATER branch again (longer, life 3): ignored
$ :x &noun [%add 2.000.000.000.000.000.333]   (then the add log entry)
{"state":"failed","tip":"2000000000000000333","ship":null,"at":1796256441,"why":"conflict"}
# the later branch's first event alone: ignored
$ :x &noun [%add 2.000.000.000.000.000.111]   (then the add log entry)
{"state":"failed","tip":"2000000000000000111","ship":null,"at":1796256446,"why":"conflict"}
# the pinned chain again: confirmed
$ :x &noun [%add 2.000.000.000.000.000.055]   (then the add log entry)
{"state":"verified","tip":"2000000000000000055","ship":"~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud","at":1796256451,"why":null}
$ agent /x/peer/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud (selected keys)
{"status": "verified", "source": "manual", "attested": false, "life": 1, "rift": 0, "tip": "2000000000000000055", "chain": ["2000000000000000055"], "rival": "2000000000000000111", "fief": null, "replies": 0, "why": null, "handle": "alice", "name": "Alice", "created": "2026-11-30T10:05:23.000Z"}
$ jael /lyfe/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
[~ 1]
$ jael /puby/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud/1
[ ~ [ suite=2 pass 0xde0.b6b3.a764.001b.ef05.b59d.3b20.0003.b037.8e19.8075.e888.e4ff.… ]]
$ jael /puby/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud/3
~
$ ames /peers/~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
[ life=1 rift=0 pass 0xde0.b6b3.a764.001b.ef05.b59d.3b20.0003.b037.8e19.8075.e888.e4ff.… sponsor=~ricmud route=[~ [direct=%.n lane=[%.y p=~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud]]] qos=%dead snd=2 rcv=0]

$ shiptest eval (pure:m !>((en:json:html (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))) %cold))))
[]
```

**Part II: the packet path, fork at event 2.** B is pinned to the LATER branch `[b1 b2l b3l]` (life 3, rift 1;
how it got there is in 9.4). `/subscriptions` is Jael's `[yen ney nel]`: on a fake ship it is empty, because
Jael answers a fake ship's `%public-keys` with synthetic keys and records no subscriber. That is why the
`%ruin` of a switch changes nothing here (`snd=2` before and after) and why its effect is NOT shown by this
run.

```
## FORK RULE part II: the packet path (a %writ task handed to Jael), fork at event 2.  B is pinned to the LATER branch [b1 b2l b3l], life 3, rift 1
$ shiptest dojo |hi ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev --settle 5

$ agent /x/peer/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev (selected keys)
{"status": "verified", "source": "packet", "attested": true, "life": 3, "rift": 1, "tip": "2100000000000000444", "chain": ["2100000000000000111", "2100000000000000222", "2100000000000000444"], "rival": null, "fief": null, "replies": 0, "why": null, "handle": "bob_x", "name": "Bob ☕ <img src=x onerror=alert(1)>", "created": "2026-12-01T08:00:00.000Z"}
$ jael /lyfe/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[~ 3]
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/2
~
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/3
[ ~ [ suite=2 pass 0xe92.596f.d629.00de.7492.cb7e.b148.0003.b037.8e19.801f.c384.adc9.… ]]
$ jael /fief (the entry for ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev)
~
$ ames /peers/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[ life=3 rift=1 pass 0xe92.596f.d629.00de.7492.cb7e.b148.0003.b037.8e19.801f.c384.adc9.… sponsor=~hapsev route=[~ [direct=%.n lane=[%.y p=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev]]] qos=%dead snd=2 rcv=0]

# the EARLIER branch [b1 b2e]: life 2 (LOWER), rift 0 (LOWER), another key
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b2e>]
$ agent /x/peer/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev (selected keys)
{"status": "verified", "source": "packet", "attested": true, "life": 2, "rift": 0, "tip": "2100000000000000200", "chain": ["2100000000000000111", "2100000000000000200"], "rival": "2100000000000000444", "fief": null, "replies": 1, "why": null, "handle": "bob_x", "name": "Bob ☕ <img src=x onerror=alert(1)>", "created": "2026-12-01T08:00:00.000Z"}
$ jael /lyfe/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[~ 2]
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/2
[ ~ [ suite=2 pass 0xe92.596f.d629.0064.7492.cb7e.b148.0003.b037.8e19.80c2.2488.dd58.… ]]
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/3
~
$ jael /fief (the entry for ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev)
~
$ ames /peers/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[ life=2 rift=0 pass 0xe92.596f.d629.0064.7492.cb7e.b148.0003.b037.8e19.80c2.2488.dd58.… sponsor=~hapsev route=[~ [direct=%.n lane=[%.y p=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev]]] qos=%unborn snd=2 rcv=0]

$ shiptest show .^(* %j /(scot %p our)/subscriptions/(scot %da now)/(scot %p our))
[0 0 0]

# the LATER branch again, by packet: [b1 b2l b3l] (life 3, higher than the pin's 2) -> ignored, negative-cached
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b3l>]
$ shiptest eval (pure:m !>((en:json:html (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))) %cold))))
[{"tip":"2100000000000000444","ship":"~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev","tries":1,"until":1796256622,"why":"conflict"}]

# and its shorter form [b1 b2l] -> ignored too (cold is per tip, so this one is walked)
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b2l>]
$ shiptest eval (pure:m !>((en:json:html (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))) %cold))))
[{"tip":"2100000000000000222","ship":"~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev","tries":1,"until":1796256630,"why":"conflict"}]

$ agent /x/peer/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev (selected keys)
{"status": "verified", "source": "packet", "attested": true, "life": 2, "rift": 0, "tip": "2100000000000000200", "chain": ["2100000000000000111", "2100000000000000200"], "rival": "2100000000000000222", "fief": null, "replies": 1, "why": null, "handle": "bob_x", "name": "Bob ☕ <img src=x onerror=alert(1)>", "created": "2026-12-01T08:00:00.000Z"}
$ jael /lyfe/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[~ 2]
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/2
[ ~ [ suite=2 pass 0xe92.596f.d629.0064.7492.cb7e.b148.0003.b037.8e19.80c2.2488.dd58.… ]]
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/3
~
$ jael /fief (the entry for ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev)
~
$ ames /peers/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[ life=2 rift=0 pass 0xe92.596f.d629.0064.7492.cb7e.b148.0003.b037.8e19.80c2.2488.dd58.… sponsor=~hapsev route=[~ [direct=%.n lane=[%.y p=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev]]] qos=%unborn snd=2 rcv=0]

# STALE PREFIX: [b1] by packet (A7 %old: no fetch, no cold entry) and by URL (V3 %regress)
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b1>]
mock X requests during that writ: 0
$ :x &noun [%add 2.100.000.000.000.000.111]   (then the add log entry)
{"state":"failed","tip":"2100000000000000111","ship":null,"at":1796256525,"why":"regress"}
$ shiptest eval (pure:m !>((en:json:html (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))) %cold))))
[{"tip":"2100000000000000222","ship":"~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev","tries":1,"until":1796256630,"why":"conflict"}]

$ agent /x/peer/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev (selected keys)
{"status": "verified", "source": "packet", "attested": true, "life": 2, "rift": 0, "tip": "2100000000000000200", "chain": ["2100000000000000111", "2100000000000000200"], "rival": "2100000000000000222", "fief": null, "replies": 1, "why": null, "handle": "bob_x", "name": "Bob ☕ <img src=x onerror=alert(1)>", "created": "2026-12-01T08:00:00.000Z"}
$ jael /lyfe/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[~ 2]
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/2
[ ~ [ suite=2 pass 0xe92.596f.d629.0064.7492.cb7e.b148.0003.b037.8e19.80c2.2488.dd58.… ]]
$ jael /fief (the entry for ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev)
~
$ ames /peers/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[ life=2 rift=0 pass 0xe92.596f.d629.0064.7492.cb7e.b148.0003.b037.8e19.80c2.2488.dd58.… sponsor=~hapsev route=[~ [direct=%.n lane=[%.y p=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev]]] qos=%unborn snd=2 rcv=0]

# PREFIX UPDATE (case b): [b1 b2e b3], life 3, rift 1, states a fief
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b3>]
ames: lamp ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev static ip .203.0.113.9 port 4000
$ agent /x/peer/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev (selected keys)
{"status": "verified", "source": "packet", "attested": true, "life": 3, "rift": 1, "tip": "2100000000000000333", "chain": ["2100000000000000111", "2100000000000000200", "2100000000000000333"], "rival": "2100000000000000222", "fief": "203.0.113.9:4000", "replies": 1, "why": null, "handle": "bob_x", "name": "Bob ☕ <img src=x onerror=alert(1)>", "created": "2026-12-01T08:00:00.000Z"}
$ jael /lyfe/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[~ 3]
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/2
~
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/3
[ ~ [ suite=2 pass 0xe92.596f.d629.00a6.f492.cb7e.b148.0003.b037.8e19.80dc.3b1d.1166.… ]]
$ jael /fief (the entry for ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev)
[~ [%if p=.203.0.113.9 q=4.000]]
$ ames /peers/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[ life=3 rift=1 pass 0xe92.596f.d629.00a6.f492.cb7e.b148.0003.b037.8e19.80dc.3b1d.1166.… sponsor=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev route=[~ [direct=%.y lane=[%.y p=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev]]] qos=%unborn snd=2 rcv=0]

# a FOREIGN-AUTHOR reply to the tip (id ...555, author 78, an event text copied from the thread), and 9 replies under the tip
$ :x &noun [%add 2.100.000.000.000.000.555]   (then the add log entry)
{"state":"failed","tip":"2100000000000000555","ship":null,"at":1796256551,"why":"author"}
$ shiptest eval ;<  ~  bind:m  (poke-our %x %noun !>([%recheck ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev]))
;<  ~  bind:m  (sleep ~s5)
(pure:m !>('rechecked'))
rechecked

$ agent /x/peer/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev (selected keys)
{"status": "verified", "source": "manual", "attested": true, "life": 3, "rift": 1, "tip": "2100000000000000333", "chain": ["2100000000000000111", "2100000000000000200", "2100000000000000333"], "rival": "2100000000000000222", "fief": "203.0.113.9:4000", "replies": 9, "why": null, "handle": "bob_x", "name": "Bob ☕ <img src=x onerror=alert(1)>", "created": "2026-12-01T08:00:00.000Z"}
$ jael /lyfe/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[~ 3]
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/3
[ ~ [ suite=2 pass 0xe92.596f.d629.00a6.f492.cb7e.b148.0003.b037.8e19.80dc.3b1d.1166.… ]]
$ jael /fief (the entry for ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev)
[~ [%if p=.203.0.113.9 q=4.000]]
$ ames /peers/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[ life=3 rift=1 pass 0xe92.596f.d629.00a6.f492.cb7e.b148.0003.b037.8e19.80dc.3b1d.1166.… sponsor=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev route=[~ [direct=%.y lane=[%.y p=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev]]] qos=%unborn snd=2 rcv=0]
```

In order: the earlier branch `[b1 b2e]` REPLACED the pin at a lower life and rift (Jael `/lyfe` `[~ 2]`,
`/puby/…/2` the pass of `b2e`, `/puby/…/3` gone; Ames life 2, rift 0, that pass; `rival` the old tip); the later
branch shown again by packet, at its higher life 3 and in its shorter form, changed nothing and was
negative-cached `conflict`; the stale prefix `[b1]` by packet made no request to X at all (A7) and by URL
ended `regress`; `[b1 b2e b3]` was a normal update (life 3, rift 1, and the fief appears in Jael and in the
runtime's `ames: lamp` line); a reply to the tip by another account, with a valid event text, ended `author`
and changed nothing; nine replies under the tip changed only the number shown (`replies: 9`; the recheck made
the record `manual`). C, the other signing key under the same root, is held as its own comet throughout
(last block of 9.4).

### 9.4 Found here: the release runtime dies when a fief is withdrawn

The first live fork switch (9.3, part I) killed the ship's runtime. The console:

```
home: bailing out
Stacktrace:
0   gw-vere                             u3m_stacktrace + 264
1   gw-vere                             u3m_bail + 328
2   gw-vere                             _ames_fief + 660
3   gw-vere                             _ames_ef_fief + 92
4   gw-vere                             _mesa_io_kick + 908
5   gw-vere                             u3_auto_kick + 216
6   gw-vere                             _pier_on_lord_work_done + 64
7   gw-vere                             _lord_on_plea + 1804
8   gw-vere                             _newt_read_cb + 140
…
```
(`home: bailing out`, then the process is gone; the tmux pane closes.) To separate the fork switch from the
fief, a plain update was run on the same, not yet fixed, agent: B from nothing to `[b1]`, to `[b1 b2l]` (which
states a fief), to `[b1 b2l b3l]` (which states none). No fork, no `%ruin`, packet path:

```
## is it the fork switch, or any verdict that DROPS a fief?  a plain update (case b): [b1] -> [b1 b2l] (fief) -> [b1 b2l b3l] (no fief)
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b1>]
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b2l>]
ames: lamp ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev static ip .203.0.113.9 port 4000
$ agent /x/peer/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev (selected keys)
{"status": "verified", "source": "packet", "attested": true, "life": 2, "rift": 0, "tip": "2100000000000000222", "chain": ["2100000000000000111", "2100000000000000222"], "rival": null, "fief": "203.0.113.9:4000", "replies": 1, "why": null, "handle": "bob_x", "name": "Bob ☕ <img src=x onerror=alert(1)>", "created": "2026-12-01T08:00:00.000Z"}
$ jael /lyfe/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[~ 2]
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/2
[ ~ [ suite=2 pass 0xe92.596f.d629.006f.7492.cb7e.b148.0003.b037.8e19.8072.30ca.4063.… ]]
$ ames /peers/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[ life=2 rift=0 pass 0xe92.596f.d629.006f.7492.cb7e.b148.0003.b037.8e19.8072.30ca.4063.… sponsor=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev route=[~ [direct=%.y lane=[%.y p=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev]]] qos=%unborn snd=0 rcv=0]

$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b3l>]
# the king died again, same stack; after a restart the event is in (jael and ames hold life 3 of [b1 b2l b3l]):
$ agent /x/peer/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev (selected keys)
{"status": "verified", "source": "packet", "attested": true, "life": 3, "rift": 1, "tip": "2100000000000000444", "chain": ["2100000000000000111", "2100000000000000222", "2100000000000000444"], "rival": null, "fief": null, "replies": 0, "why": null, "handle": "bob_x", "name": "Bob ☕ <img src=x onerror=alert(1)>", "created": "2026-12-01T08:00:00.000Z"}
$ jael /lyfe/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[~ 3]
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/3
[ ~ [ suite=2 pass 0xe92.596f.d629.00de.7492.cb7e.b148.0003.b037.8e19.801f.c384.adc9.… ]]
$ ames /peers/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[ life=3 rift=1 pass 0xe92.596f.d629.00de.7492.cb7e.b148.0003.b037.8e19.801f.c384.adc9.… sponsor=~hapsev route=[~ [direct=%.n lane=[%.y p=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev]]] qos=%dead snd=0 rcv=0]
```

The same stack, at the third writ. And the first release's own agent does it too. The pier copy taken before
the migration (9.2: desk revision 23) was started in place of the ship and given the same three writs:

```
## the FIRST RELEASE's agent (a copy of the pier taken before the migration: %x revision 23 = c037a69): a peer's newer event drops its fief
$ shiptest show ud:.^(cass:clay %cw /(scot %p our)/x/(scot %da now))
23
strict off
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b1>]
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b2l>]
ames: lamp ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev static ip .203.0.113.9 port 4000
$ agent /x/peer/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev (selected keys)
{"status": "verified", "source": "packet", "life": 2, "rift": 0, "tip": "2100000000000000222", "fief": "203.0.113.9:4000", "loose": true}
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b3l>]      (life 3, no fief)
the runtime is gone (no gw-vere process for this pier)
```

Cause, from Jael's source (`sys/vane/jael.hoon`, `+public-keys:feel`): given a `%full` point whose fief is `~`
for a ship whose fief it holds, Jael deletes the fief and gives `%fief` with `[who ~]`; Ames passes that to the
runtime (`[%give %fief …]` on the unix duct), and the stack shows the runtime's Ames driver bailing in
`_ames_fief`. The Arvo event is already committed when the effect runs, so nothing is lost but the process:
after each restart the agent, Jael and Ames held the new point (9.3 part I; and for B: life 3 of
`[b1 b2l b3l]`, Jael's fief entry gone).

The fix on the %x side is SPEC 6.4: `+give-point` in `lib/x-core`. The verdict keeps the fief Jael holds (read
from Jael's `/fief` scry) when the chain states none. With it, on the same ship: a fief CHANGE, then both ways
of dropping a fief:

```
## a fief CHANGE, then the two ways a chain can DROP a fief Jael holds (fork switch; plain update).  Before the fix each of the two killed the runtime
# [.. b3 b4l]: the LATER reply to b3, life 4, fief changed to 203.0.113.10:4001
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b4l>]
ames: lamp ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev static ip .203.0.113.10 port 4001
$ agent /x/peer/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev (selected keys)
{"status": "verified", "source": "packet", "attested": true, "life": 4, "rift": 1, "tip": "2100000000000000650", "chain": ["2100000000000000111", "2100000000000000200", "2100000000000000333", "2100000000000000650"], "rival": "2100000000000000222", "fief": "203.0.113.10:4001", "replies": 0, "why": null, "handle": "bob_x", "name": "Bob ☕ <img src=x onerror=alert(1)>", "created": "2026-12-01T08:00:00.000Z"}
$ jael /lyfe/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[~ 4]
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/4
[ ~ [ suite=2 pass 0xe92.596f.d629.0145.7492.cb7e.b148.0003.b037.8e19.80ed.de15.9380.… ]]
$ jael /fief (the entry for ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev)
[~ [%if p=.203.0.113.10 q=4.001]]
$ ames /peers/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[ life=4 rift=1 pass 0xe92.596f.d629.0145.7492.cb7e.b148.0003.b037.8e19.80ed.de15.9380.… sponsor=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev route=[~ [direct=%.y lane=[%.y p=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev]]] qos=%unborn snd=2 rcv=0]

# FORK SWITCH at event 4 to [.. b3 b4e]: EQUAL life 4, another key, NO fief in the thread
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b4e>]
the ship is alive
$ agent /x/peer/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev (selected keys)
{"status": "verified", "source": "packet", "attested": true, "life": 4, "rift": 1, "tip": "2100000000000000600", "chain": ["2100000000000000111", "2100000000000000200", "2100000000000000333", "2100000000000000600"], "rival": "2100000000000000650", "fief": null, "replies": 1, "why": null, "handle": "bob_x", "name": "Bob ☕ <img src=x onerror=alert(1)>", "created": "2026-12-01T08:00:00.000Z"}
$ jael /lyfe/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[~ 4]
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/4
[ ~ [ suite=2 pass 0xe92.596f.d629.012c.7492.cb7e.b148.0003.b037.8e19.804a.4f2d.a366.… ]]
$ jael /fief (the entry for ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev)
[~ [%if p=.203.0.113.10 q=4.001]]
$ ames /peers/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[ life=4 rift=1 pass 0xe92.596f.d629.012c.7492.cb7e.b148.0003.b037.8e19.804a.4f2d.a366.… sponsor=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev route=[~ [direct=%.y lane=[%.y p=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev]]] qos=%unborn snd=2 rcv=0]

# PLAIN UPDATE that states no fief: [.. b4e b5], life 5, rift 2
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b5>]
the ship is alive
$ agent /x/peer/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev (selected keys)
{"status": "verified", "source": "packet", "attested": true, "life": 5, "rift": 2, "tip": "2100000000000000700", "chain": ["2100000000000000111", "2100000000000000200", "2100000000000000333", "2100000000000000600", "2100000000000000700"], "rival": "2100000000000000650", "fief": null, "replies": 0, "why": null, "handle": "bob_x", "name": "Bob ☕ <img src=x onerror=alert(1)>", "created": "2026-12-01T08:00:00.000Z"}
$ jael /lyfe/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[~ 5]
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/4
~
$ jael /puby/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev/5
[ ~ [ suite=2 pass 0xe92.596f.d629.015e.7492.cb7e.b148.0003.b037.8e19.80a8.2f27.8021.… ]]
$ jael /fief (the entry for ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev)
[~ [%if p=.203.0.113.10 q=4.001]]
$ ames /peers/~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev
[ life=5 rift=2 pass 0xe92.596f.d629.015e.7492.cb7e.b148.0003.b037.8e19.80a8.2f27.8021.… sponsor=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev route=[~ [direct=%.y lane=[%.y p=~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev]]] qos=%unborn snd=2 rcv=0]

# the losing branch [.. b3 b4l] again
$ |pass [%j %writ %x ~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev <pass b4l>]
$ shiptest eval (pure:m !>((en:json:html (~(got by ((om:dejs:format same) .^(json %gx /(scot %p our)/x/(scot %da now)/state/json))) %cold))))
[{"tip":"2100000000000000650","ship":"~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev","tries":1,"until":1796256724,"why":"conflict"}]

# two %spawn replies to ONE root with DIFFERENT signing keys are two comets, both held:
$ agent /x/peer/~mitwyt-rilwel-lagrus-tilper--nibwes-rivnel-paslyt-lodryx (selected keys)
{"status": "verified", "source": "packet", "attested": true, "life": 1, "rift": 0, "tip": "2100000000000000150", "chain": ["2100000000000000150"], "rival": null, "fief": null, "replies": 1, "why": null, "handle": "bob_x", "name": "Bob ☕ <img src=x onerror=alert(1)>", "created": null}
$ jael /lyfe/~mitwyt-rilwel-lagrus-tilper--nibwes-rivnel-paslyt-lodryx
[~ 1]
$ jael /puby/~mitwyt-rilwel-lagrus-tilper--nibwes-rivnel-paslyt-lodryx/1
[ ~ [ suite=2 pass 0xe92.596f.d629.004b.7492.cb7e.b148.0003.b037.8e19.802e.f296.82fc.… ]]
$ jael /fief (the entry for ~mitwyt-rilwel-lagrus-tilper--nibwes-rivnel-paslyt-lodryx)
~
$ ames /peers/~mitwyt-rilwel-lagrus-tilper--nibwes-rivnel-paslyt-lodryx
[ life=1 rift=0 pass 0xe92.596f.d629.004b.7492.cb7e.b148.0003.b037.8e19.802e.f296.82fc.… sponsor=~lodryx route=~ qos=%unborn snd=0 rcv=0]
```

`[.. b3 b4l]` changed the fief (an ordinary effect: `ames: lamp … .203.0.113.10 port 4001`). The fork switch to
`[.. b3 b4e]` - EQUAL life 4, another key, no fief in the thread - left the ship alive, Jael with the pass of
`b4e` at life 4 and STILL the fief `203.0.113.10:4001`, Ames with that pass and the self sponsor a fief needs,
and the record with `fief: null` (what the thread says). The plain update to `b5` (life 5, rift 2, no fief):
the same. The losing branch again: `conflict`. The price of the rule is SPEC 14.16: the route stays at the last
stated address until the thread states another one.

### 9.5 Teeth

Each mutation on a COPY of `dist-x/`, committed (revisions 27 to 36), the matching test files run; then the real
tree again (revision 37) and the whole suite (160 OK).

```
=== mutation 1: lib/x-verify.hoon: '?:((lth i.new i.pin) %win %lose)' -> '?:((gth i.new i.pin) %win %lose)'
    FAILED        /tests/lib/x-verify/test-teeth-fork
    FAILED        /tests/lib/x-verify/test-fork-the-lower-id-wins
    FAILED        /tests/lib/x-verify/test-fork-mirror
    FAILED        /tests/lib/x-verify/test-fork
    FAILED        /tests/lib/x-verify/test-fixture-fork
    FAILED        /tests/lib/x-core/test-fork-switch-needs-jael-and-room-rules
    FAILED        /tests/lib/x-core/test-fork-order-of-arrival-does-not-matter
    FAILED        /tests/lib/x-core/test-fork-only-the-authors-valid-events-are-branches
    FAILED        /tests/lib/x-core/test-fork-d-the-later-branch-loses
    FAILED        /tests/lib/x-core/test-fork-d-the-earlier-branch-wins
    FAILED        /tests/lib/x-core/test-fork-another-signing-key-is-another-comet
    FAILED        /tests/lib/x-core/test-fork-after-a-switch
    FAILED        /tests/lib/x-core/test-a-held-fief-is-never-withdrawn
    2 files built, 63 arms run: 50 OK, 13 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 2: lib/x-verify.hoon: '?~  new  %behind' -> '?~  new  %ahead'
    FAILED        /tests/lib/x-verify/test-teeth-fork
    FAILED        /tests/lib/x-verify/test-fork-mirror
    FAILED        /tests/lib/x-verify/test-fork-all-relations
    FAILED        /tests/lib/x-verify/test-fork
    FAILED        /tests/lib/x-verify/test-fixture-fork
    1 files built, 21 arms run: 16 OK, 5 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 3: lib/x-core.hoon: '?:  &(?=(^ f) ?=([~ %lose] rel))' -> '?:  &(?=(^ f) ?=([~ %behind] rel))'
    FAILED        /tests/lib/x-core/test-fork-switch-needs-jael-and-room-rules
    FAILED        /tests/lib/x-core/test-fork-order-of-arrival-does-not-matter
    FAILED        /tests/lib/x-core/test-fork-d-the-later-branch-loses
    FAILED        /tests/lib/x-core/test-fork-after-a-switch
    1 files built, 42 arms run: 38 OK, 4 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 4: lib/x-core.hoon: '=/  switch=?  ?=([~ %win] rel)' -> '=/  switch=?  |'
    FAILED        /tests/lib/x-core/test-fork-switch-needs-jael-and-room-rules
    FAILED        /tests/lib/x-core/test-fork-order-of-arrival-does-not-matter
    FAILED        /tests/lib/x-core/test-fork-only-the-authors-valid-events-are-branches
    FAILED        /tests/lib/x-core/test-fork-d-the-earlier-branch-wins
    FAILED        /tests/lib/x-core/test-fork-another-signing-key-is-another-comet
    FAILED        /tests/lib/x-core/test-fork-after-a-switch
    FAILED        /tests/lib/x-core/test-a-held-fief-is-never-withdrawn
    1 files built, 42 arms run: 35 OK, 7 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 5: lib/x-core.hoon: '~[(ruin-card who) ver]' -> '~[ver (ruin-card who)]'
    FAILED        /tests/lib/x-core/test-v10-ruin-before-verdict
    FAILED        /tests/lib/x-core/test-fork-switch-needs-jael-and-room-rules
    FAILED        /tests/lib/x-core/test-fork-order-of-arrival-does-not-matter
    FAILED        /tests/lib/x-core/test-fork-only-the-authors-valid-events-are-branches
    FAILED        /tests/lib/x-core/test-fork-d-the-earlier-branch-wins
    FAILED        /tests/lib/x-core/test-fork-b-pin-is-a-prefix
    FAILED        /tests/lib/x-core/test-fork-another-signing-key-is-another-comet
    FAILED        /tests/lib/x-core/test-a-held-fief-is-never-withdrawn
    FAILED        /tests/app/x/test-fork-switch-keeps-a-fief-jael-holds
    FAILED        /tests/app/x/test-fork-switch-gives-ruin-then-verdict
    2 files built, 64 arms run: 54 OK, 10 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 6: lib/x-core.hoon: 'pon(fief had, sponsor `who)' -> 'pon'
    FAILED        /tests/lib/x-core/test-a-held-fief-is-never-withdrawn
    FAILED        /tests/app/x/test-fork-switch-keeps-a-fief-jael-holds
    2 files built, 64 arms run: 62 OK, 2 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 7: app/x.hoon: '(~(run by ids.old) ident-from-0)' -> '*(map @p ident)'
    FAILED        /tests/app/x/test-load-state-0-migrates
    1 files built, 22 arms run: 21 OK, 1 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 8: app/x.hoon: 'block.old' -> '*(set @p)'
    FAILED        /tests/app/x/test-load-state-0-migrates
    1 files built, 22 arms run: 21 OK, 1 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 9: app/x.hoon: '(skip ~(tap by cold.old) |=([* c=chill] =(%unsettled why.c)))' -> '(skip ~(tap by cold.old) |=([* c=chill] =(%conflict why.c)))'
    FAILED        /tests/app/x/test-load-state-0-migrates
    1 files built, 22 arms run: 21 OK, 1 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
=== mutation 10: app/x.hoon: '?~(why.i checked.i first.i)' -> 'checked.i'
    FAILED        /tests/app/x/test-load-state-0-migrates
    1 files built, 22 arms run: 21 OK, 1 FAILED, 0 CRASHED, 0 files did not build; thread ok=n
```

### 9.6 The HTTP surface, the UI and the CLI against the running agent

`tools/httpcheck.py` now checks the exact key sets (top level and `own`), that no key of the removed rule is
served, that `POST /apps/x/api/accept` is 404 and that `strict` alone is not a setting:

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
ok   GET /api/state -> 200 with exactly the keys of CONTRACT 4.6
ok   state.own has exactly its 20 keys
ok   no key of the removed settled-tip rule
ok   state.csrf is a @uv token
ok   state.registered is true
ok   POST without x-csrf-token -> 403 csrf
ok   POST with a wrong token -> 403 csrf
ok   POST text/plain -> 415 content-type
ok   POST of more than 4,096 bytes -> 413 too-large
ok   POST unparseable -> 400 bad-json
ok   POST /config without refresh -> 400 bad-json
ok   POST /config with the removed strict setting alone -> 400 bad-json
ok   POST /accept (removed) -> 404 not-found
ok   POST /add with a non-canonical id -> 400 bad-id
ok   POST /add with an id over 2^63-1 -> 400 bad-id
ok   POST /forget with a bad ship -> 400 bad-ship
ok   POST /recheck for an unknown ship -> 200 ok
ok   POST /forget for an unknown ship -> 200 ok
ok   POST /unblock for an unknown ship -> 200 ok
ok   GET /api/nothing -> 404
ok   GET /api/config -> 405
ok   POST /api/state -> 405
ok   POST /config changes refresh (an unknown key beside it is ignored)
ok   refresh is clamped to one hour
ok   setting restored
all checks passed
```

The UI smoke over the state the live agent served (`--dump-state`, then `smoke.js --live FILE --print`; `--print`
is new and writes what the page shows as text). The X display name with markup in it is text, not HTML:

```
$ python3 tools/httpcheck.py --pier $PIER --dump-state $WORK/live-state.json
all checks passed
$ node tools/ui-mock/smoke.js --live $WORK/live-state.json --print
own card: Groundwire ID / ~nec / X identity / none: this ship's key is not an %x key
identities: Groundwire ID | X account | Posts | Status | Life / rift | Address | Last checked | Learned from | Actions
identities: .champagne.append.adjourn.invert.unpack.forbids.intend.toward.effete.resist.befit.adored | @bob_xBob ☕ <img src=x onerror=alert(1)>id 77 | root 2100000000000000000newest 21000000000000007005 key eventsroot posted 2026-12-01T08:00:00.000Z | verifiedignored a later competing key post: 2100000000000000650 | 5 / 2 | none | 3 min agonext in 2 d | signed attestationfirst seen 11 min ago | RecheckForgetBlock
identities: .rebrand.transcribe.canal.invert.unveils.absolves.bizarre.equate.vaccine.aflame.betray.bespoke | @bob_xBob ☕ <img src=x onerror=alert(1)>id 77 | root 2100000000000000000newest 21000000000000001501 key event1 reply on X | verified | 1 / 0 | none | 18 min agonext in 24 h | signed attestationfirst seen 18 min ago | RecheckForgetBlock
identities: .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine | @aliceAliceid 42 | root 2000000000000000000newest 20000000000000000551 key eventroot posted 2026-11-30T10:05:23.000Z | added by operator (X-only trust)ignored a later competing key post: 2000000000000000111 | 1 / 0 | none | 6 min agonext in 2 d | operator (by post link)first seen 2 h ago | RecheckForgetBlock
LIVE OK: 3 peers, 9 add-log entries, 1 cold entries rendered
```
(The fake DOM joins the text of nested elements without spaces.) For every peer the Groundwire ID (the
mnemonym), the X handle, display name and numeric id, the post ids, the root's date and the fork note come
from the live agent's JSON.

**Our own identity card could not be shown from a live ship**: `~nec` is a fake galaxy, its key is not an %x
key, and the card says so (first line above; `own.nym` is null for a name that is not a comet, and the page
shows the @p). The nearest thing that was run: the REAL agent, on this ship, inside `tests/app/x.hoon`'s
`test-own-chain` (the agent runs as the vector comet under `lib/test-agent` with a mocked Jael and the fixture
posts as Iris responses). A scratch copy of that test file printed the body of its `GET /apps/x/api/state`;
that JSON through the same smoke:

```
own: {"nym": ".resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine", "x": true, "match": true, "checked": 946684800, "name": "Alice", "author": "42", "state": "verified", "root": "2000000000000000000", "jael_rift": 0, "tip": "2000000000000000111", "handle": "alice", "events": 1, "fief": null, "life": 1, "replies": 1, "ship": "~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud", "created": "2026-11-30T10:05:23.000Z", "rift": 0, "jael_life": 1, "why": null}
$ node tools/ui-mock/smoke.js --live $WORK/own-state-from-test.json --print
own card: Groundwire ID / .resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine / X account / @alice Alice / X user id / 42 / Own thread / verified / Root post / 2000000000000000000 posted 2026-11-30T10:05:23.000Z / Newest key post / 2000000000000000111 1 reply on X / Key events / 1 / Thread life / rift / 1 / 0 / Jael life / rift / 1 / 0 match / Published address / none (cannot be reached first) / Last checked / 0 s ago
LIVE OK: 0 peers, 0 add-log entries, 0 cold entries rendered
```
(`checked` is the test's clock, 2000-01-01.) A booted %x comet's own card has not been looked at.

The CLI, with a scratch `XGW_HOME` whose one identity directory points at the fake ship:

```
## the real CLI against the live agent (a scratch XGW_HOME whose identity directory points at the fake ship)
$ xgw status
~nec  stage installed  running
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "xgw status", "human_action": null, "error": null, "who": "~nec", "nym": "", "life": 1, "rift": 0, "mock": true, "running": true, "breach_pending": false, "state": {"registered": true, "test": true, "halt": null, "busy": {"jobs": 0, "queued": 0}, "own": {"nym": null, "x": false, "match": null, "checked": null, "name": null, "author": null, "state": "none", "root": null, "jael_rift": null, "tip": null, "handle": null, "events": null, "fief": null, "life": null, "replies": null, "ship": "~nec", "created": null, "rift": null, "jael_life": null, "why": null}, "peers": 3}}
[exit 0]

$ xgw peers
~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev  verified  attested  fork: the later branch (post 2100000000000000650) is ignored
~mitwyt-rilwel-lagrus-tilper--nibwes-rivnel-paslyt-lodryx  verified  attested
~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud  verified  fork: the later branch (post 2000000000000000111) is ignored
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "", "human_action": null, "error": null, "peers": [{"ship": "~tadlut-havsyd-natrus-roppeg--nalmed-sicpel-fonsyp-hapsev", "nym": ".champagne.append.adjourn.invert.unpack.forbids.intend.toward.effete.resist.befit.adored", "handle": "bob_x", "name": "Bob \u2615 <img src=x onerror=alert(1)>", "status": "verified", "attested": true, "source": "packet", "replies": 0, "life": 5, "rift": 2, "why": null, "tip": "2100000000000000700", "rival": "2100000000000000650"}, {"ship": "~mitwyt-rilwel-lagrus-tilper--nibwes-rivnel-paslyt-lodryx", "nym": ".rebrand.transcribe.canal.invert.unveils.absolves.bizarre.equate.vaccine.aflame.betray.bespoke", "han …
[exit 0]

$ xgw add-peer https://x.com/alice/status/2000000000000000333
error: the peer was not added: conflict (that post is on the LATER branch of a fork: the thread's author also posted an EARLIER reply to the same post, and the earlier reply is the one every verifier follows)
XGW-RESULT {"ok": false, "stage": "installed", "next_step": "xgw peers shows the chain this ship follows; ask the peer for the URL of its newest event on it", "human_action": null, "error": "the peer was not added: conflict (that post is on the LATER branch of a fork: the thread's author also posted an EARLIER reply to the same post, and the earlier reply is the one every verifier follows)", "why": "conflict", "ship": null}
[exit 1]

$ xgw add-peer https://x.com/alice/status/2000000000000000055
added ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
note: this thread has a fork. This ship follows the EARLIER reply; the later branch (post 2000000000000000333) is ignored
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "xgw hi ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud", "human_action": null, "error": null, "ship": "~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud", "why": null, "tip": "2000000000000000055", "rival": "2000000000000000333", "replaced": false}
[exit 0]

$ xgw recheck ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
XGW-RESULT {"ok": true, "stage": "installed", "next_step": "xgw peers", "human_action": null, "error": null, "peer": {"ship": "~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud", "nym": ".resides.inscribed.infect.deluxe.deduct.entomb.largesse.beholds.rotates.receipt.transcend.routine", "handle": "alice", "name": "Alice", "status": "verified", "attested": false, "source": "manual", "replies": 0, "life": 1, "rift": 0, "why": null, "tip": "2000000000000000055", "rival": "2000000000000000333"}}
[exit 0]

$ xgw strict on
error: usage: argument cmd: invalid choice: 'strict' (choose from 'doctor', 'setup', 'begin', 'finalize', 'boot', 'wait', 'install-desk', 'status', 'url', 'code', 'add-peer', 'peers', 'recheck', 'forget', 'hi', 'stop', 'start', 'restart', 'breach', 'revoke', 'mock', 'selftest')
XGW-RESULT {"ok": false, "stage": "installed", "next_step": "xgw --help", "human_action": null, "error": "usage: argument cmd: invalid choice: 'strict' (choose from 'doctor', 'setup', 'begin', 'finalize', 'boot', 'wait', 'install-desk', 'status', 'url', 'code', 'add-peer', 'peers', 'recheck', 'forget', 'hi', 'stop', 'start', 'restart', 'breach', 'revoke', 'mock', 'selftest')"}
[exit 2]

$ xgw accept ~nacmev-hopnyx-bostyl-binfyr--mosreb-podsug-falfex-ricmud
error: usage: argument cmd: invalid choice: 'accept' (choose from 'doctor', 'setup', 'begin', 'finalize', 'boot', 'wait', 'install-desk', 'status', 'url', 'code', 'add-peer', 'peers', 'recheck', 'forget', 'hi', 'stop', 'start', 'restart', 'breach', 'revoke', 'mock', 'selftest')
XGW-RESULT {"ok": false, "stage": "installed", "next_step": "xgw --help", "human_action": null, "error": "usage: argument cmd: invalid choice: 'accept' (choose from 'doctor', 'setup', 'begin', 'finalize', 'boot', 'wait', 'install-desk', 'status', 'url', 'code', 'add-peer', 'peers', 'recheck', 'forget', 'hi', 'stop', 'start', 'restart', 'breach', 'revoke', 'mock', 'selftest')"}
[exit 2]

$ xgw add-peer --accept-replies https://x.com/alice/status/2000000000000000055
error: usage: unrecognized arguments: --accept-replies
XGW-RESULT {"ok": false, "stage": "installed", "next_step": "xgw --help", "human_action": null, "error": "usage: unrecognized arguments: --accept-replies"}
[exit 2]
```

### 9.7 What had to be fixed

The two implementers' trees built and passed on the release kernel as delivered: the first commit was taken and
157 arms passed. Changed during this run:

1. **`lib/x-core.hoon`, `app/x.hoon`, `lib/x-json.hoon`: a verdict never withdraws a fief Jael holds** (9.4;
   SPEC 6.4, 10.5, 14.6, 14.9, 14.16, Appendix E). New `+give-point`; the env of `lib/x-core` gained `fyef`
   (the fief Jael holds for a ship), which `app/x.hoon` answers from Jael's `/fief` scry. New arms:
   `test-a-held-fief-is-never-withdrawn` (x-core), `test-fork-switch-keeps-a-fief-jael-holds` (app),
   `test-jael-fief-scry` (kernel: the type the agent asks Jael for nests the type Jael produces).
2. `tests/kernel.hoon`: my first version of the new arm edited an ARM with `%=` (`-find.keys`); the tally said
   `1 files did not build` and the arm was rewritten.
3. `tools/ui-mock/smoke.js`: `--print` for `--live`.
4. SPEC 10.5 said the switch sequence was source reading only; it now says what was observed and what was not.

### 9.8 Not verified

- **What `%ruin` does** in a fork switch: on a fake ship Jael has no `%public-keys` subscriber, so the breach
  reaches neither Ames nor Gall (flows were still there after every switch). It needs a ship with real keys.
- **Anything on a real comet**, as in section 6: the own-ship check after the migration (`+on-load` starts it;
  a fake ship has no %x identity), the own card in a browser, `xgw install-desk` over a running first-release
  agent (here the commit was made with `shiptest commit`), two %x comets exchanging packets across a switch.
- **The fief rule against real routing**: that Jael and the runtime keep the old route was read back from
  Jael's `/fief` and Ames' peer state; no packet was sent to it.
- A migration of a state-0 with jobs in flight or a queue, live (the Hoon arm covers it).
- The real X endpoint: nothing was fetched from it in this run.
- A browser: the page was rendered by `app.js` under Node only.

The run ended with Ctrl-D in the dojo; the ship is down.
