# CLAUDE.md

Read `AGENTS.md` and follow it exactly. It is the whole script for getting a user an %x comet.

The rules that hold even if you read nothing else:

1. Never print, log, copy, summarise or commit a ring, a feed, a seed or the ship's `+code`.
   Do not `cat`, `grep` or open anything under `secret/`, any `*.feed`, `*.uw`, `*.ring` file, or `vere.log` lines
   that carry them. The human runs `./xgw code` themselves.
2. Never post, reply, delete or edit anything on X for the user, by any means (API, browser automation, a script).
   You show the exact text; the human posts it.
3. Verify effects, not exit codes: after every step read the `XGW-RESULT` line and run `./xgw status`.
4. Stop and ask when a command exits 3. Run the same command again when it exits 4. Do not improvise around exit 1.
