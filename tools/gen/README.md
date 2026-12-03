# tools/gen — generators for the shared vectors and the generated Hoon tests

`vectors/vectors.json`, `vectors/fixtures/*.json`, `desk/fix/*.txt` and
`desk/tests/lib/x-{codec,post,verify}.hoon` are GENERATED. Do not edit them by hand. After any change to the
protocol rules (`tools/xgw/codec.py`, `verify.py`, `xapi.py`, or the Hoon libraries), from the repository root:

    python3 tools/gen_vectors.py --write     # vectors/vectors.json + vectors/fixtures/ from the Python twin (tools/xgw)
    make fix                                 # desk/fix/*.txt (the copies that ride in the desk)
    python3 tools/gen/gen_hoon_tests.py      # desk/tests/lib/x-codec.hoon, x-post.hoon, x-verify.hoon
    make test                                # Python suite + every vector against the Hoon libraries under `eval`

then the ship suite (`docs/TESTING.md`). `gen_hoon_tests.py --selfcheck FILE` also writes an expression that
`urbit eval` can run to prove every embedded cord literal is the bytes it claims.

`make test` and `tools/evalcheck.py` look for an eval binary in `$XGW_EVAL` first, then in the installed release
under `XGW_HOME`. Set `XGW_EVAL` when the tests must not touch a real identity's home.

- `tools/gen_vectors.py` is the in-repo form of the design generator (`gen.py` over the reference twin `xref.py`):
  same scenarios, same order, same output bytes, but it imports `tools/xgw` instead of a separate twin. Without
  `--write` it only compares.
- `tools/evalcheck.py` is the in-repo form of the design cross-check (`mkcheck.py`).
- `gen_hoon_tests.py` embeds every vector as a Hoon literal; the hand-written arms (edge cases, teeth) live in
  its templates, so new Hoon test arms for these three files are added THERE.
