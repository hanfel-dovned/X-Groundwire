UI mock for desk/app/x (no ship needed)

  python3 tools/ui-mock/server.py            # then open http://127.0.0.1:8099/apps/x
  python3 tools/ui-mock/server.py --guest    # not logged in: 307 on the page, 401 on the API

Samples (CONTRACT 4.6 shapes); switch while running at /mock/use/<name>:
  state.json          a normal ship: attested, operator-added, loose and stale records; cold; add log
  state-empty.json    a ship whose key is not %x, nothing in any list
  state-trouble.json  test mode, breaker open, not registered, own mismatch, strict on, "accept anyway"
  state-hostile.json  markup and wrong types in every X-sourced field; nothing may render as HTML

The mock sends the contract's response headers (CSP included) and the contract's POST checks.
Its handling of POSTs is a rough stand-in, not the agent's logic.

  node tools/ui-mock/smoke.js                # renders every sample through app.js in a fake DOM
