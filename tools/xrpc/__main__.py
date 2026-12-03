"""xrpc command line: `xrpc serve` runs the node; `xrpc fakex` runs a fake X API over an xgw mock directory."""
import argparse
import logging
import os
import signal
import stat
import sys
import threading

from .node import Node
from .server import make_server
from .store import Store
from .xclient import Client
from . import fakex


def _token(args):
    tok = os.environ.get("XRPC_BEARER_TOKEN", "")
    if args.token_file:
        st = os.stat(args.token_file)
        if st.st_mode & (stat.S_IRWXG | stat.S_IRWXO):
            sys.exit("xrpc: %s is readable by group or others; chmod 600 it" % args.token_file)
        with open(args.token_file, encoding="utf-8") as fh:
            tok = fh.read().strip()
    if not tok:
        sys.exit("xrpc: no X API bearer token (set XRPC_BEARER_TOKEN or pass --token-file)")
    return tok


def serve(args):
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    store = Store(args.db)
    client = Client(_token(args), base=args.api_base)
    node = Node(store, client, synd_base=args.syndication_base, interval=args.interval, overlap=args.overlap,
                query_max=args.query_max, daily_cap=args.daily_read_cap)
    srv = make_server(store, node, host=args.listen, port=args.port, max_roots=args.max_roots,
                      new_roots_per_hour=args.new_roots_per_hour, trust_proxy=args.trust_proxy,
                      verbose=args.verbose)
    stop = threading.Event()
    worker = threading.Thread(target=node.run, args=(stop,), daemon=True)
    worker.start()

    def _stop(*_):
        stop.set()
        threading.Thread(target=srv.shutdown, daemon=True).start()
    signal.signal(signal.SIGTERM, _stop)
    signal.signal(signal.SIGINT, _stop)
    logging.info("xrpc listening on %s:%d, db %s", args.listen, srv.server_address[1], args.db)
    srv.serve_forever()
    worker.join(5)


def main(argv=None):
    ap = argparse.ArgumentParser(prog="xrpc", description="The Groundwire X RPC node.")
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("serve", help="run the node")
    s.add_argument("--db", default="xrpc.sqlite3")
    s.add_argument("--listen", default="127.0.0.1")
    s.add_argument("--port", type=int, default=8790)
    s.add_argument("--token-file", help="file holding the X API bearer token (mode 600); else $XRPC_BEARER_TOKEN")
    s.add_argument("--api-base", default="https://api.x.com")
    s.add_argument("--syndication-base", default=None, help="override X's embed endpoint (tests)")
    s.add_argument("--interval", type=int, default=60, help="seconds between polls")
    s.add_argument("--overlap", type=int, default=900, help="seconds each poll reaches back")
    s.add_argument("--query-max", type=int, default=512, help="longest search query your X plan accepts")
    s.add_argument("--daily-read-cap", type=int, default=20000, help="posts read per UTC day before stopping")
    s.add_argument("--max-roots", type=int, default=10000)
    s.add_argument("--new-roots-per-hour", type=int, default=30, help="per client address")
    s.add_argument("--trust-proxy", action="store_true", help="take the client address from X-Forwarded-For")
    s.add_argument("--verbose", action="store_true")
    f = sub.add_parser("fakex", help="a fake X API v2 search service over an xgw mock directory")
    f.add_argument("--dir", required=True)
    f.add_argument("--port", type=int, default=8791)
    args = ap.parse_args(argv)
    if args.cmd == "serve":
        return serve(args)
    tok = os.environ.get("XRPC_BEARER_TOKEN", "fake-token")
    srv = fakex.make_server(args.dir, tok, args.port)
    print("fake X API on http://127.0.0.1:%d (bearer token from $XRPC_BEARER_TOKEN)" % srv.server_address[1])
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    sys.exit(main())
