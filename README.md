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
  Never edit it, and never delete it to post it again. Anyone may reply to it: other replies are never looked at.
- Post each key reply ONCE. If your account ever posts two key replies to the same post (a fork), every verifier
  follows the EARLIER one.
- **Never delete the root post** unless you mean to kill the identity. That is the kill switch.

To publish a fief add `--fief IP:PORT --publish-ip-ok` to `xgw begin`. Tool state (keys, pier, logs) lives in
`~/.x-groundwire` (`XGW_HOME`), never in this repository.

## Trust model

- **X is the trust root.** Nothing on X is signed. A verifier believes what X's CDN serves over TLS. X, its CDN,
  or anyone who can impersonate them to a verifier, can deny any identity, and can impersonate one to an operator
  who adds it by URL.
- **Whoever controls the X account controls the comet. This is intended.** Taking over the account and posting a
  key event is how the identity changes hands.
- **Two credentials exist:** the *ring* (the signing seed, on the owner's disk) and the *X account*.
  - A peer verified from a packet needed both: Ames checked a signature by the key in the name, and the thread
    stated that key. The UI calls this "verified" (`attested`).
  - A peer added by URL needed **only the X account**. The UI calls this "added by operator (X-only trust)".
    Whoever controls the account can make an operator who re-adds it install a different encryption key.
- The name commits the signing key and the root post id, nothing else. The encryption key, life, rift and fief
  are whatever the thread says.
- A verifier pins the chain of event posts it accepts for a name. Shown another valid chain of that name it
  takes newer events, ignores an older state, and where the two chains FORK (two replies by the author to the same
  post) it follows the EARLIER reply - the lower post id - even if that means replacing what it held. Replies by
  other accounts never count, and no reply count decides anything. Background refresh never installs a different
  key.
- The agent only ever gives positive verdicts and, rarely, a withdrawal ("stale notice") after three spaced
  observations over at least 24 hours that the thread is gone or edited while a control post still loads. It
  never gives a negative verdict.

## Needs fixing

This is a prototype. Three things must be fixed before anyone relies on it.

1. **Nobody watches a thread move.** A verifier reads posts by id and cannot list the replies of a post, so it
   never discovers a new key post on its own. A peer learns a new key only when the comet sends it a packet at
   the higher life or its operator adds the new link. The intended behaviour is the X equivalent of watching an
   ownership sat: every verifier polls each known thread every few minutes, sees a new reply by the author and
   acts on it. That needs a source that can list an author's replies under a post.
2. **The account holder can fork a comet.** They can post two different key replies to the same post (at the
   root or anywhere down the chain) and show each to different peers. Each verifier accepts the branch it is
   shown. The earlier reply is canonical, but that only takes effect once a verifier has seen both. The same
   reply-listing source fixes this: a verifier that can see every reply by the author always picks the earliest.
3. **The signing key cannot rotate.** On the release kernel the signing key is tied to the name, so `%rekey` and
   `%breach` change only the encryption key and a leaked ring is permanent. This is a kernel limit; it lifts when
   the kernel separates the name from the current signing key. The tooling here will then need the new ring
   layout and a live rekey command. Once that lands, the thread is the only thing tying a key to a name, which
   makes items 1 and 2 more important.

The fix for items 1 and 2 is started: `xrpc`, the X RPC node, watches threads with a paid X API token and serves
post ids to verifiers (`docs/RPC.md`). The `%x` agent does not use it yet.

## Known limitations

Stated plainly. Section 14 of the spec has the full list.

1. **The endpoint is unofficial.** %x reads `cdn.syndication.twimg.com/tweet-result`, X's embed backend. It is
   undocumented, has no SLA, and X's terms restrict automated access. X can change or block it at any time. Then
   nothing new verifies and existing peers are kept, not withdrawn.
2. **A leaked ring cannot be repaired.** The signing key *is* the name and cannot rotate. `%rekey` and `%breach`
   change only the encryption key. Whoever holds an old ring can sign for the name forever. The only kill switch
   is deleting the root post: new verifiers stop at once, verifiers that already pinned the identity only after
   three strikes over 24 hours.
3. **A newer key event can be hidden from a new verifier.** A post cannot say "I am the latest", and a verifier
   reads posts by id: it cannot list the replies of a post. A fresh verifier can be handed a *superseded* key
   (never one the thread did not state) and keeps it until it hears the newer life. Reply counts are not used as
   a hint: anyone can reply on X, so they prove nothing, and a rule built on them let any X user block an identity.
4. **Forks converge only when both branches are seen.** If the account posts two key replies to the same post,
   the earlier one is canonical. A verifier that was only ever shown the later branch follows it until a packet or
   an operator add shows it the earlier one; until then verifiers can disagree. The ship on the losing branch
   cannot see that it lost. An event cannot be taken back by deleting it and posting again: verifiers that saw the
   deleted one refuse the replacement for good.
5. **Reachability** is as in "Network reality": %x-only, fief needed on one side, IP published with a fief, and a
   fief cannot be withdrawn: verifiers that held it keep routing to the old address until the thread states a
   new one (a defect of the release runtime, which dies when told a fief is gone; SPEC 6.4, 14.16).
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
11. **What has been run, and what has not** (`docs/TESTING.md` has the commands and outputs). On a fake ship
    booted from the release pill: the desk builds, the Hoon suite passes, Jael registers the agent, a verdict
    and a fork switch reach Jael, the state migration holds, the web surface answers as specified, `%gw-btc`
    coexists. On one real comet against the real X endpoint: `begin`, a real `%spawn` post, `finalize`, first
    boot, `install-desk`, and the agent verifying its own thread. **Not run:** two %x comets talking over Ames,
    a `%rekey` or `%breach` on real X, a peer added from a real packet, Linux.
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

## Licensing

X-Groundwire is a Groundwire project. This repository carries no licence file yet.

Vendored files are unchanged copies (see `vendor/PINS` for the exact commit and hash, and `THIRD-PARTY.md` for the
notices):

- **Urbit** (`pkg/base-dev`, MIT, Copyright (c) 2015 Urbit): `lib/default-agent.hoon`, `lib/skeleton.hoon`,
  `lib/dbug.hoon`, `lib/server.hoon`, `lib/test.hoon`, the `mar/` files, and the docket files
  (`lib/docket.hoon`, `sur/docket.hoon`, `mar/docket-0.hoon`).
- **Groundwire** (gwbtc/groundwire, MIT): `lib/mnemonyms.hoon` and its word list `fil/wordlists/english.txt`;
  `tools/xgw/wordlist.txt` is the same list and `tools/xgw/connsock.py` is adapted from Causeway.
- **Dalten Collective**: `lib/schooner.hoon`, with modifications credited in the file header.
- **Tlon**: `desk/lib/test-agent.hoon`, with one line changed so that it builds on the release kernel (see the
  file header).
