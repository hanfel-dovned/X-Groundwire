#!/bin/sh
# e2e-local.sh: two MOCK identities on one machine, talking to each other through a mock X.
#
# NEVER RUN AS PART OF THE TEST SUITE, AND NOT YET RUN AT ALL: it boots two real ships from the pinned
# release (several GB of disk, many minutes).  It is the live acceptance check of CONTRACT section 7:
#   - both ships boot with the loopback gateway stub and `-k` feeds
#   - `xgw install-desk --api-base` puts each agent in test mode and Jael accepts the registration
#   - `xgw add-peer` both ways, then `xgw hi` both ways (each side verified the other from the mock X)
# Not covered here: the strike schedule after `xgw mock rm` (it needs days, or an agent built with a
# shortened clock).
#
# Usage:  XGW_HOME=/some/empty/dir sh tools/e2e-local.sh        (never your real ~/.x-groundwire)
set -eu

HERE="$(cd "$(dirname "$0")/.." && pwd)"
XGW="$HERE/xgw"
: "${XGW_HOME:?set XGW_HOME to an empty directory outside the repo}"
export XGW_HOME
X="$XGW_HOME/mock-x"
PORT="${XGW_E2E_MOCK_PORT:-8787}"
BASE="http://127.0.0.1:$PORT"
mkdir -p "$X"

result() { printf '%s\n' "$1" | sed -n 's/^XGW-RESULT //p' | tail -1; }
field()  { python3 -c 'import json,sys; v=json.loads(sys.argv[1]).get(sys.argv[2]); print("" if v is None else v)' "$1" "$2"; }

# run <ok codes> <args...>: repeat while the command exits 4; print its output; fail on any other code
run() {
  want="$1"; shift
  n=0
  while :; do
    set +e; out="$("$XGW" "$@")"; code=$?; set -e
    [ "$code" = 4 ] && [ "$n" -lt 80 ] && { n=$((n+1)); sleep 5; continue; }
    printf '%s\n' "$out"
    case " $want " in *" $code "*) return 0 ;; esac
    echo "e2e: xgw $* exited $code" >&2; exit 1
  done
}

cleanup() {
  for id in ${ID_A:-} ${ID_B:-}; do "$XGW" stop --id "$id" >/dev/null 2>&1 || true; done
  [ -n "${MOCK_PID:-}" ] && kill "$MOCK_PID" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

run "0" doctor
run "0" setup
"$XGW" mock serve --dir "$X" --port "$PORT" >"$XGW_HOME/mock-x.log" 2>&1 &
MOCK_PID=$!

# mint <handle> <author id> <udp port>: root post, begin, spawn reply, finalize, boot, wait, install-desk
mint() {
  out="$(run "0" mock post --dir "$X" --author-id "$2" --handle "$1" --text "hello groundwire from $1")"
  root="$(field "$(result "$out")" id)"
  out="$(run "3" begin --root-url "https://x.com/$1/status/$root" --mock-x "$X" --fief "127.0.0.1:$3" --publish-ip-ok --wait 110)"
  text_file="$(field "$(result "$out")" text_file)"
  out="$(run "0" mock post --dir "$X" --author-id "$2" --handle "$1" --reply-to "$root" --text-file "$text_file")"
  tip="$(field "$(result "$out")" id)"
  run "0" finalize --id "$root" --spawn-url "https://x.com/$1/status/$tip" >&2
  run "0" boot --id "$root" >&2
  run "0" wait --id "$root" >&2
  run "0" install-desk --id "$root" --api-base "$BASE" >&2
  echo "$root $tip"
}

set -- $(mint alice 42 31401); ID_A="$1"; TIP_A="$2"
set -- $(mint bob 43 31402);   ID_B="$1"; TIP_B="$2"

WHO_A="$(field "$(result "$(run "0" status --id "$ID_A")")" who)"
WHO_B="$(field "$(result "$(run "0" status --id "$ID_B")")" who)"

run "0" add-peer --id "$ID_A" "$TIP_B"
run "0" add-peer --id "$ID_B" "$TIP_A"
run "0" hi --id "$ID_A" "$WHO_B"
run "0" hi --id "$ID_B" "$WHO_A"
run "0" peers --id "$ID_A"
run "0" peers --id "$ID_B"
echo "e2e: OK  $WHO_A <-> $WHO_B"
