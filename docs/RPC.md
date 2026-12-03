# The X RPC node (`xrpc`)

`%x` verifiers cannot see new posts on X by themselves: X's free embed endpoint reads a post by id but cannot
list the replies to one. `xrpc` is the piece that can. Groundwire runs it with a paid X API token, the way an
Ethereum node serves `%eth-watcher` and a Bitcoin node serves `%gw-btc`. Verifiers poll it to watch every %x
thread they care about move.

## Trust

The node serves **post ids only**: which posts the thread's author made under a root, and what each one replies
to. It never serves post text. A verifier fetches every id it is told about from X itself and runs the same
verification as before. So a node can **hide** a post (by not listing it) but cannot **forge** one. A verifier
that wants to rule out hiding asks more than one node, including one its operator runs.

Serving ids only is also what X's developer terms allow a service to redistribute.

## How it works

1. **Register.** A client asks `GET /v1/thread/<root>` about a root the node has not seen. The node answers
   `202 pending` and, in the background, fetches the root from X's free embed endpoint. The root must pass the
   %x rule: its text is exactly the word `groundwire` (whitespace and ASCII case aside) and it is not a reply.
   That fixes the thread's author. Validation costs nothing.
2. **Backfill.** One full-archive search, `conversation_id:<root> from:<author> is:reply -is:retweet`, from the
   root's creation time, collects every reply the author has made anywhere under the root.
3. **Poll.** Every `--interval` seconds (default 60) one recent-search pass covers every registered thread,
   many threads per query joined with `OR`. Each pass reaches back `--overlap` seconds (default 15 minutes)
   before the previous pass, because X's search index lags; posts are kept once by id. If the node was down
   long enough that recent search (7 days) no longer covers the gap, the catch-up pass uses full-archive search.
4. **Serve.** Every post the node learns gets the next number in a change feed. Verifiers keep a cursor.

Every post is checked against its root's author and conversation before it is kept, whatever X returned. Each
post carries an `event` hint: whether its text parses as a %x event (`<op> <nym> <data>`). Verifiers re-check.

## API

All responses are JSON. Post ids, user ids and roots are decimal strings (they exceed JavaScript's safe
integers). Only `GET` is accepted.

### `GET /v1/thread/<root>`

| status | body | meaning |
|---|---|---|
| 200 | `{"root","author","status":"ready","head","posts":[{"id","parent","event"}]}` | the author's replies under the root, oldest first |
| 202 | `{"root","status":"pending"}`, header `Retry-After: 5` | being validated or backfilled; asking about a new root registers it |
| 404 | `{"root","status":"invalid","reason"}` | not a %x root: `root-text`, `root-is-a-reply`, `root-not-found`, `root-tombstone`, `root-unreachable`, ... Forgotten after an hour, so it can be asked again |
| 400 | `{"error":"bad-id"}` | not an id from 1 to 2^63-1 without leading zeros |
| 429 | `{"error":"too-many-new-roots"}` | this address registered too many new roots this hour |
| 503 | `{"error":"full"}` | the node holds `--max-roots` threads |

`parent` is the post a reply answers; the first event's parent is the root. `head` is the feed position the
answer reflects, so a client can start following `/v1/changes` from there.

### `GET /v1/changes?since=<seq>[&limit=<n>][&root=<root>...]`

`{"head","next","more","posts":[{"seq","root","id","parent","event"}]}`, oldest first. `limit` is 1 to 1000
(default 1000); up to 64 `root` filters. Ask again with `since=<next>` while `more` is true. A client following
one node keeps one cursor for everything; nothing is ever removed from the feed.

### `GET /v1/health`

`{"ok","version","head","roots","last_poll","interval_s","paused_until","reads_today","daily_cap","x_error","now"}`.
`ok` is false while X is rate-limiting the node, rejecting its token, or the daily read cap is spent. Times are
unix milliseconds.

## How a verifier uses it

1. Learn of a comet (a packet, or an operator's link), and fetch `/v1/thread/<root>` until it is `ready`.
2. Take the author's posts in order. Where two replies share a parent, the lower id is the canonical one
   (the fork rule). Fetch each event from X by id and verify the chain as today; the thread's newest valid event
   is the comet's current key.
3. Every minute or so, read `/v1/changes` from its cursor, filtered to the roots it holds. A new event post means
   a `%rekey` or `%breach`: fetch it from X, verify it, and give Jael the new point at once.

This removes the two gaps the README lists: a verifier no longer needs to be told the newest post (so `xtr` stops
being needed), and it sees every branch of a fork, so it always picks the earliest. The `%x` agent does not use
the node yet; that is the next piece of work.

## Running it

Python 3.9 or newer, standard library only.

```sh
chmod 600 x-token                     # an X API app-only bearer token, pay-per-use plan
./xrpc serve --token-file x-token --db /var/lib/xrpc/xrpc.sqlite3 --port 8790
```

It listens on `127.0.0.1` by default. Put a TLS reverse proxy in front of it for public use and pass
`--trust-proxy` so per-address limits see the real client.

| flag | default | |
|---|---|---|
| `--interval` | 60 | seconds between polls; this is how quickly verifiers can see a new event |
| `--overlap` | 900 | seconds each poll reaches back to catch posts X indexed late |
| `--query-max` | 512 | longest query the X plan accepts; more threads per query means fewer requests |
| `--daily-read-cap` | 20000 | posts read per UTC day before all paid work stops |
| `--max-roots` | 10000 | threads the node will watch |
| `--new-roots-per-hour` | 30 | new registrations per client address |

The token is read from `--token-file` (refused unless mode 600) or `$XRPC_BEARER_TOKEN`. It is never logged
or served.

### Cost

X bills per post returned. Validation uses the free embed endpoint. Backfill reads each thread's replies once.
Polls return only posts created in the last window, and X does not bill a post twice in one UTC day, so the
steady cost is close to the number of new replies authors post under their own %x threads. Requests that
return nothing cost nothing. The daily cap is the backstop.

### Local testing without X

`./xrpc fakex --dir <mock-dir>` serves a fake X API search over the same mock post directory `./xgw mock` writes,
and `--api-base` / `--syndication-base` point the node at it and at `./xgw mock serve`. `tests/test_xrpc.py` runs
the whole node that way.

## Not done yet

- **The `%x` agent does not use the node yet.**
- **Deletions are not reported.** The feed only grows; verifiers learn a deletion by fetching the post.
- **Edits are not tracked.** An edited post gets a new id on X; the node lists what search returns.
- **Never run against the real X API.** The client follows X's documented search API (field names in both
  spellings X currently uses), but no request has been made with a real token. The first deployment should
  watch `/v1/health` closely.
