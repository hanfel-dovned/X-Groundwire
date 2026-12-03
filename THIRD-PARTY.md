# Third-party files

Everything under `vendor/` is an unchanged, byte-for-byte copy of a file from another repository.
`vendor/PINS` lists, for each one: the path inside the desk, the source repository, the commit, the source path
and the sha256 of the file. `make verify-vendor` checks them. Do not edit files under `vendor/`.

This repository carries no licence file yet (see README, "Licensing").
This file records where the vendored files come from and reproduces the notice their licence requires.

## From urbit (`gwbtc/urbit`, branch `gw/release`, `pkg/base-dev/`) — MIT

`lib/default-agent.hoon`, `lib/skeleton.hoon`, `lib/dbug.hoon`, `lib/server.hoon`, `lib/test.hoon`,
`mar/hoon.hoon`, `mar/kelvin.hoon`, `mar/bill.hoon`, `mar/noun.hoon`, `mar/mime.hoon`, `mar/txt.hoon`,
`mar/txt-diff.hoon`, `mar/html.hoon`, `mar/js.hoon`, `mar/css.hoon`, `mar/json.hoon`

```
The MIT License (MIT)

Copyright (c) 2015 Urbit

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.```

## From Groundwire, Urbit core, Dalten Collective and Tlon (as carried in gwbtc/groundwire, branch `gw/release`)

Groundwire code is MIT. The docket files are Urbit core (MIT, notice above). `lib/schooner.hoon` is by Dalten
Collective, with modifications credited in its header. `lib/test-agent.hoon` is a Tlon library.

| desk path | source path | note |
|---|---|---|
| `lib/mnemonyms.hoon` | `gw-btc/lib/mnemonyms.hoon` | Groundwire, MIT: mnemonym encoder |
| `fil/wordlists/english.txt` | `gw-btc/fil/wordlists/english.txt` | Groundwire, MIT: its 2,048-word list |
| `lib/schooner.hoon` | `gw-btc/lib/schooner.hoon` | Dalten Collective, with modifications credited in the file header |
| `lib/docket.hoon` | `gw-btc/lib/docket.hoon` | Urbit core (MIT): docket library as carried in the gw-btc desk |
| `sur/docket.hoon` | `gw-btc/sur/docket.hoon` | |
| `mar/docket-0.hoon` | `gw-btc/mar/docket-0.hoon` | |
| `lib/test-agent.hoon` (in `desk/lib/`, not `vendor/`) | `vendor/tlon-lib/lib/test-agent.hoon` | carried there as a vendored Tlon library. **One line differs** from the source (`+do-leave`; the file header says what and why): the upstream line does not compile on the release kernel |

Python files that derive from gwbtc/groundwire (`tools/xgw/connsock.py` from `causeway/desktop/gw/`, and
`tools/xgw/wordlist.txt`, the same word list) are Groundwire code (MIT).
