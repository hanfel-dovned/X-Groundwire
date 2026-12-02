# Security

%x is experimental. This file says what it protects, what it does not, how to handle its secrets, and how to
report a problem. The full analysis is section 14 of [`docs/SPEC.md`](docs/SPEC.md).

## Reporting a vulnerability

Use the repository's private vulnerability reporting on GitHub (Security tab, "Report a vulnerability").
If that is not enabled, open an issue that says only "security report, please open a private channel" and wait.
Never put a ring, a feed, a seed, a `+code`, or a working exploit against a live identity in a public issue.

Useful in a report: the spec section or file involved, the posts or bytes that trigger it (mock fixtures are best:
`xgw mock post`), what a verifier did, and what it should have done.

In scope: anything that makes a verifier install a key the thread did not state, accept a lower life or a different
key at the same life, withdraw an honest identity, crash or wedge Jael, Ames or the agent, leak a secret from the
tooling, or get past the HTTP surface's session and CSRF checks.
Known and stated limitations (below) are not new findings, but a cheaper way to exploit one is.

## What the design relies on

- X, its CDN and the web PKI. Nothing on X is signed.
- The kernel: Ames verifies the packet signature against the key in the comet's name before it asks %x anything;
  Jael only accepts verdicts from the registered agent.
- The operator's own machine: the ring and the pier are plain files.

## What it does not protect against

- **X or its CDN lying or blocking.** They can deny any identity. On the add-by-URL path they can impersonate one.
- **X account takeover.** The new holder can post a higher-life event. Operators who re-add by URL install it.
- **A leaked ring.** It cannot be rotated away. Delete the ROOT post to kill the identity (`xgw revoke` prints the
  steps). New verifiers stop at once; verifiers that pinned it stop after 3 strikes over at least 24 hours.
- **A hidden newer event at a fresh verifier** when `strict` is off (the default): it may install a superseded
  key, flagged `loose`, until it hears the newer life. With `strict` on, any X user can instead block an identity
  at new verifiers with one reply.
- **Equivocation by the account holder.**
- **Loss of a verifier's records** (`|nuke`, test mode): the rollback floor for those names goes with them.
- **Privacy.** The thread ties a comet, an X handle and, with a fief, an IP address together in public.
  Every verifier's fetches are visible to X.
- Kernel-level denial of service outside %x (spec 14.9).

## Secrets

| secret | where | rule |
|---|---|---|
| ring (signing + messaging seeds) | `$XGW_HOME/ids/<root id>/secret/ring*.uw`, mode 0600 | never leaves the machine; back it up offline; old `ring.life<N>.uw` files are kept and are just as sensitive |
| boot feed | `secret/boot.feed` | deleted by `xgw wait` after a successful boot |
| web login code (`+code`) | printed by `xgw code` | the human runs it; never paste it anywhere |
| pier | `ids/<root id>/pier/` | holds the keys in the ship's state; never boot a pier from `archive/` (`DO-NOT-BOOT`) |

`XGW_HOME` defaults to `~/.x-groundwire` and is never inside the repository. The tool is written so that secrets
never appear in argv, the environment, stdout, stderr, logs, `state.json` or tracebacks; a case where one does is
a vulnerability. `.gitignore` excludes `*.feed`, `*.uw`, `*.ring`, `*.key`, `*.phrase`, `secret/`; do not force-add.

Coding agents: `AGENTS.md` forbids reading, printing or committing any of these and forbids posting on X.

## The web UI

Bound under `/apps/x` on the ship. The page and the API need an Eyre session; every change is a POST with a JSON
content type and a CSRF token. Text that came from X is rendered as text only, under a strict content security
policy. By default `xgw boot` binds HTTP to 127.0.0.1. Exposing it (`--public-http`) puts the ship's login page on
the network: use a reverse proxy with TLS.

## Test mode

`xgw ... --mock-x`, `--api-base` and `XGW_X_BASE` point fetches at a local mock of X. An agent in test mode shows
a permanent banner, accepts loopback fiefs, and can never leave test mode without `|nuke`. A real identity refuses
these switches. Never run a real identity against a mock.

## Supply chain

- The runtime and pill are downloaded by `xgw setup` from one pinned release tag and checked against sha256 values
  compiled into the tool; anything else needs an explicit `--tag T --sha256 H`.
- Vendored Hoon is pinned in `vendor/PINS` (repo, commit, path, sha256); `make verify-vendor` checks it and
  `make dist` refuses to build if it fails.
- The Python tool uses the standard library only.

## Not verified yet

See README, "Known limitations", item 11: several kernel-facing behaviours were established by reading source and
by `urbit eval`, not by running a live ship, and no real `%spawn` post had been verified against live X when this
was written.
