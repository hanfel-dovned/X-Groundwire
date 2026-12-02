# Third-party files

Everything under `vendor/` is an unchanged, byte-for-byte copy of a file from another repository.
`vendor/PINS` lists, for each one: the path inside the desk, the source repository, the commit, the source path
and the sha256 of the file. `make verify-vendor` checks them. Do not edit files under `vendor/`.

The licence of this repository's own files has not been decided (see README, "Licensing: to be decided").
This file only records where the vendored files come from and reproduces the notice their licence requires.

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

## From gwbtc/groundwire (branch `gw/release`) — NO LICENCE FILE

That repository carries no licence. Redistribution of these files is an OPEN ITEM for the owner of this
repository to settle before it is made public.

| desk path | source path | note |
|---|---|---|
| `lib/mnemonyms.hoon` | `gw-btc/lib/mnemonyms.hoon` | mnemonym encoder |
| `fil/wordlists/english.txt` | `gw-btc/fil/wordlists/english.txt` | its 2,048-word list |
| `lib/schooner.hoon` | `gw-btc/lib/schooner.hoon` | file header: "Dalten Collective, with modifications"; upstream licence not recorded in the source repository |
| `lib/docket.hoon` | `gw-btc/lib/docket.hoon` | docket library as carried in the gw-btc desk |
| `sur/docket.hoon` | `gw-btc/sur/docket.hoon` | |
| `mar/docket-0.hoon` | `gw-btc/mar/docket-0.hoon` | |
| `lib/test-agent.hoon` (in `desk/lib/`, not `vendor/`) | `vendor/tlon-lib/lib/test-agent.hoon` | carried there as a vendored Tlon library; upstream licence not recorded in the source repository. **One line differs** from the source (`+do-leave`; the file header says what and why): the upstream line does not compile on the release kernel |

Python files that derive from gwbtc/groundwire (`tools/xgw/connsock.py` from `causeway/desktop/gw/`, and
`tools/xgw/wordlist.txt`, the same word list) are in the same position.
