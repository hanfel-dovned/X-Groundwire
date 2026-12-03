UI mock for desk/app/x (no ship needed)

  python3 tools/ui-mock/server.py            # then open http://127.0.0.1:8099/apps/x
  python3 tools/ui-mock/server.py --guest    # not logged in: 307 on the page, 401 on the API

Samples (CONTRACT 4.6 shapes); switch while running at /mock/use/<name>:
  state.json          a normal ship: own identity card, attested, operator-added and stale records, a peer
                      for which a later competing key post was ignored; cold; add log; fetch budget
  state-empty.json    a ship whose key is not %x, nothing in any list
  state-trouble.json  test mode, breaker open, not registered, own mismatch, no published address,
                      a fork loser (conflict) in the cold list and the add log
  state-hostile.json  markup, bidi overrides, 200-character names and wrong types in every X-sourced
                      field, own identity included; nothing may render as HTML or become a link
  state-missing.json  almost every field absent; the page shows a dash and does not crash

The mock sends the contract's response headers (CSP included) and the contract's POST checks.
Its handling of POSTs is a rough stand-in, not the agent's logic.

  node tools/ui-mock/smoke.js                # renders every sample through app.js in a fake DOM
  node tools/ui-mock/smoke.js --live FILE [--print]   # a state object from a RUNNING agent (tools/httpcheck.py
                                             # --dump-state FILE); --print writes what the page shows as text
