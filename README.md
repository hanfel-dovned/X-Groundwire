# X-Groundwire

**%x** is a Groundwire PKI domain: comets whose identity is backed by a thread on X.com.

A Groundwire comet normally proves who it is with a Bitcoin inscription. An %x comet proves it with two posts on an
X account instead:

1. a **root** post whose whole text is the one word `groundwire`. Its id is mined into the comet's name;
2. a **`%spawn` reply** to it, by the same account, that states the comet's keys. Later replies in the same chain
   (`%rekey`, `%breach`) change the encryption key.

A ship running the `%x` agent verifies such a comet by fetching that thread from X's public embed endpoint,
rebuilding the comet's public key from what it fetched, and requiring it to match, bit for bit, the key the comet
presented. If it does, the agent gives Groundwire's Jael a positive verdict and the two ships can talk.

No X API key, no login and no bot are involved: the human posts two things by hand, the software only reads.

Status: **experimental, first version.** Read "Trust model" and "Known limitations" before relying on it for
anything. The normative description is [`docs/SPEC.md`](docs/SPEC.md).

## Network reality

- **Only ships running %x can verify an %x comet.** Today's Groundwire sponsor and ordinary `%gw-btc` comets do
  not run it and cannot hear an %x comet at all. Neither can any ship on the Urbit network.
- A fresh %x comet starts knowing nobody. Peers meet by exchanging thread URLs: A adds the URL of B's newest event
  post, and B adds A's (or B hears A's first packet and verifies it from X).
- At least one ship of each pair needs a **fief** (a published IPv4 address and port). A comet without one can
  only speak first, to peers that have one and have already added it. Two comets without fiefs cannot talk.
- A fief publishes the owner's IP address next to their X handle, permanently visible in the thread.
- The comet boots from the Groundwire release pill. Its built-in desks will keep trying to sync from the release
  sponsor, which cannot verify it. That is harmless noise.
- A useful network needs one well-known %x ship with a fief that everybody adds first. None exists yet.

## Quickstart

Requirements: macOS on Apple silicon or Linux (x86_64 / aarch64); Python 3.9 or newer (standard library only);
an X account; about 10 GB of free disk.

If you use a coding agent, point it at [`AGENTS.md`](AGENTS.md): it is the exact script. By hand:

```sh
./xgw doctor                      # check the machine
./xgw setup                       # download the pinned Groundwire release, check its sha256

# 1. Post a normal top-level post on X that says exactly "groundwire" and nothing else. Copy its link.
./xgw begin --root-url 'https://x.com/you/status/…'
#    prints the exact text of your %spawn reply: three lines separated by blank lines (and a link that pre-fills it)

# 2. Reply to YOUR OWN root post with exactly that text. Nothing else in the reply. Copy the reply's link.
./xgw finalize --spawn-url 'https://x.com/you/status/…'
#    fetches both posts, runs the verifier other ships will run, writes the boot feed

./xgw boot                        # start the ship
./xgw wait                        # repeat while it exits 4 (first boot takes minutes)
./xgw install-desk                # install %x; checks that Jael accepted the registration
./xgw url                         # where the UI is
./xgw code                        # the login code. Keep it to yourself.
```

Then exchange thread links with another %x operator:

```sh
./xgw add-peer 'https://x.com/them/status/…'   # the URL of THEIR newest event post
./xgw peers
```

Every command ends with one machine-readable line, `XGW-RESULT {...}`. Exit codes: 0 done, 1 failed, 2 usage,
3 a human has to do something (the line says what), 4 not finished, run the same command again.

Rules for the two posts:

- The root must be a top-level post, never edited, whose text is exactly the word `groundwire` (any case; nothing
  else in the post: no other word, hashtag, punctuation, link or image).
- The `%spawn` reply must be exactly the text the tool printed: no extra words, emoji, links or media.
  Never edit it. Restrict who can reply to it if you can.
- **Never delete the root post** unless you mean to kill the identity. That is the kill switch.

To publish a fief add `--fief IP:PORT --publish-ip-ok` to `xgw begin`. Tool state (keys, pier, logs) lives in
`~/.x-groundwire` (`XGW_HOME`), never in this repository.

## Trust model

- **X is the trust root.** Nothing on X is signed. A verifier believes what X's CDN serves over TLS. X, its CDN,
  or anyone who can impersonate them to a verifier, can deny any identity, and can impersonate one to an operator
  who adds it by URL.
- **Two credentials exist:** the *ring* (the signing seed, on the owner's disk) and the *X account*.
  - A peer verified from a packet needed both: Ames checked a signature by the key in the name, and the thread
    stated that key. The UI calls this "verified" (`attested`).
  - A peer added by URL needed **only the X account**. The UI calls this "added by operator (X-only trust)".
    Whoever controls the account can make an operator who re-adds it install a different encryption key.
- The name commits the signing key and the root post id, nothing else. The encryption key, life, rift and fief
  are whatever the thread says.
- A verifier pins the first chain it accepts for a name and never moves to a lower life or to a different key at
  the same life. Background refresh never installs a different key.
- The agent only ever gives positive verdicts and, rarely, a withdrawal ("stale notice") after three spaced
  observations over at least 24 hours that the thread is gone or edited while a control post still loads. It
  never gives a negative verdict.

## Known limitations

Stated plainly. Section 14 of the spec has the full list.

1. **The endpoint is unofficial.** %x reads `cdn.syndication.twimg.com/tweet-result`, X's embed backend. It is
   undocumented, has no SLA, and X's terms restrict automated access. X can change or block it at any time. Then
   nothing new verifies and existing peers are kept, not withdrawn.
2. **A leaked ring cannot be repaired.** The signing key *is* the name and cannot rotate. `%rekey` and `%breach`
   change only the encryption key. Whoever holds an old ring can sign for the name forever. The only kill switch
   is deleting the root post: new verifiers stop at once, verifiers that already pinned the identity only after
   three strikes over 24 hours.
3. **A newer key event can be hidden from a new verifier.** A post cannot say "I am the latest"; only its reply
   count hints at it. By default (`strict` off) a tip that has replies is accepted and flagged `loose`, so a fresh
   verifier can be handed a *superseded* key (never one the thread did not state) and keeps it until it hears the
   newer life. With `strict` on such a tip is refused, but then **any X user can block an identity at every new
   verifier by replying to it**. Pick your poison; the default is the warning.
4. **The account holder can equivocate** (two `%spawn` replies, two piers). Verifiers may then disagree about
   which one is the comet.
5. **Reachability** is as in "Network reality": %x-only, fief needed on one side, IP published with a fief, and
   peers keep a withdrawn fief until their runtime restarts.
6. **Withdrawal is blunt and slow.** A stale notice resets message flows on one side only. It depends on one
   control post (id 20): if X removes that post, pinned verifiers never withdraw anything.
7. **Records are the floor.** If a verifier loses its records (`|nuke`, eviction of a non-verified record, entering
   test mode), its rollback protection for those names is gone.
8. **Resource limits can be filled at a price.** 2,048 identities per verifier, 4 packet-installed names per X
   account; 384 accounts fill the automatic share, after which new peers must be added by URL.
9. **"Verified" is rare in practice.** On the release kernel a peer first added by URL is not upgraded to
   `attested` at the same life.
10. **Kernel issues outside %x** remain (Ames state per junk name, and others listed in the spec, 14.9).
    Suspending the `%x` desk makes Jael snub every ship %x vouched for.
11. **What has been run, and what has not** (spec 14.10; `docs/TESTING.md` has the commands and outputs). On a
    fake ship booted from the release pill: the desk builds, 132 Hoon test arms pass, Jael registers the agent,
    Jael's watch and pokes carry `sap.bowl == /jael`, a verdict / stale notice reaches Jael, `+on-load`
    re-registers and its crash rule holds, the web surface answers as specified, `%gw-btc` coexists. **Not run:**
    anything on a real comet (first boot with the loopback gateway stub, the own-ship chain, two comets talking
    over Ames), any request to the real X endpoint, and a real `%spawn` post (whether X keeps the text byte for
    byte — `xgw finalize` is the gate for that).
12. Platforms: no Windows, no Intel macOS. No service manager: the ship runs until you stop it or reboot.

## Repository layout

| path | what |
|---|---|
| `desk/` | this project's own desk files (agent, libraries, UI, tests, fixtures) |
| `vendor/` | pinned third-party desk files, byte-for-byte; `vendor/PINS` records repo, commit, path and sha256 of each |
| `dist-x/` | build output of `make dist` = `desk/` + the subdirectories of `vendor/`. The only tree that goes onto a ship. Not committed |
| `tools/xgw/`, `xgw` | the Python command-line tool (standard library only) |
| `tools/evalcheck.py` | runs the Hoon libraries against the shared vectors under `urbit eval`, no ship needed |
| `vectors/` | test vectors and mock X posts shared by the Hoon and Python test suites |
| `tests/` | Python unit tests |
| `docs/SPEC.md` | the specification |
| `docs/TESTING.md` | what was run on a ship, the exact commands and their output |
| `tools/shiptest.py`, `tools/httpcheck.py` | drive a throwaway ship: commit the desk, run and tally the Hoon tests, check the live HTTP surface |
| `AGENTS.md`, `CLAUDE.md` | the script for a coding agent |
| `SECURITY.md`, `THIRD-PARTY.md` | security notes; origin and notices of vendored files |

## Building and testing

```sh
make verify-vendor   # every vendored file matches vendor/PINS
make dist            # assemble dist-x/
make test            # Python unit tests + Hoon vectors under `urbit eval`
make test-ship       # how to run the Hoon agent tests (they need a real ship)
```

`make dist` fails if any file in `dist-x/` has no extension or an extension with no `mar/<ext>.hoon` (Clay drops a
whole commit silently over one such file), if a file exists in both `desk/` and `vendor/`, if `desk/fix/*.txt` are
out of date with `vectors/` (`make fix` regenerates them), or if a vendored file does not match its pin.

Hoon tests of the agent run on a ship: `-test /=x=/tests`. Use a throwaway ship; `tools/shiptest.py` commits
`dist-x/`, checks that Clay took the commit, runs the tests and counts failures, crashes and files that did not
build separately. `docs/TESTING.md` records a full run.

## Licensing: to be decided

**This repository has no licence yet.** The owner has not chosen one; until a `LICENSE` file exists, no rights are
granted to the project's own files. The `license+'MIT'` line in `desk/desk.docket-0` is a placeholder from the
design and must be brought in line with whatever is chosen.

Vendored files (unchanged copies; see `vendor/PINS` for the exact commit and hash):

From **urbit** (`gwbtc/urbit`, `pkg/base-dev`; MIT, Copyright (c) 2015 Urbit; notice in `THIRD-PARTY.md`):

- `lib/default-agent.hoon`, `lib/skeleton.hoon`, `lib/dbug.hoon`, `lib/server.hoon`, `lib/test.hoon`
- `mar/hoon.hoon`, `mar/kelvin.hoon`, `mar/bill.hoon`, `mar/noun.hoon`, `mar/mime.hoon`, `mar/txt.hoon`,
  `mar/txt-diff.hoon`, `mar/html.hoon`, `mar/js.hoon`, `mar/css.hoon`, `mar/json.hoon`

From **gwbtc/groundwire** (that repository has **no licence file**; permission to redistribute is an open item):

- `lib/mnemonyms.hoon`, `fil/wordlists/english.txt` — the mnemonym library and its word list
- `lib/schooner.hoon` — header credits Dalten Collective, with modifications
- `lib/docket.hoon`, `sur/docket.hoon`, `mar/docket-0.hoon` — as carried in the `gw-btc` desk
- `lib/test-agent.hoon` — carried there under `vendor/tlon-lib`; our copy is `desk/lib/test-agent.hoon` with one
  line changed so that it builds on the release kernel (see the file header)

`tools/xgw/wordlist.txt` and `tools/xgw/connsock.py`, if present, also derive from gwbtc/groundwire and are in the
same position.

Before this repository is made public the owner needs to: choose a licence for the project's own files; get or
confirm permission for the gwbtc/groundwire files (or replace them); fix the docket's `license` clause.
