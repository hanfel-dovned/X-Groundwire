"""A loopback stand-in for the boot gateway (SPEC 15).

The release runtime fetches `<gateway>/_~_/=lamp=/j` at first boot and gives up if it cannot.  The real
gateway would learn this machine's IP and pour its own peer table into the new ship; an %x comet gains
nothing from it.  This stub answers that one GET with the single byte 0x02 (`jam ~`: an empty galaxy
table).  `xgw boot` runs it as a detached child for the first boot only; `xgw wait` stops it.
"""
import os
import signal
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, HTTPServer

LAMP_PATH = "/_~_/=lamp=/j"
LAMP_BODY = b"\x02"


class _Handler(BaseHTTPRequestHandler):
    server_version = "xgw-lamp-stub"

    def do_GET(self):
        if self.path.split("?", 1)[0] == LAMP_PATH:
            self.send_response(200)
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("Content-Length", str(len(LAMP_BODY)))
            self.end_headers()
            self.wfile.write(LAMP_BODY)
        else:
            self.send_error(404)

    def log_message(self, fmt, *args):
        sys.stderr.write("stub: %s\n" % (fmt % args))


def serve_lamp_stub(port=0):
    """A bound (not yet serving) HTTP server on 127.0.0.1; `.server_address[1]` is the port."""
    return HTTPServer(("127.0.0.1", port), _Handler)


def spawn(id_dir, log_path, ttl=3600):
    """Start the stub detached -> (pid, port).  It exits by itself after `ttl` seconds."""
    port_file = os.path.join(str(id_dir), ".stub.port")
    try:
        os.unlink(port_file)
    except OSError:
        pass
    env = dict(os.environ)
    env["PYTHONPATH"] = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    with open(log_path, "ab") as log:
        p = subprocess.Popen([sys.executable, "-m", "xgw.gateway", port_file, str(int(ttl))], stdin=subprocess.DEVNULL,
                             stdout=log, stderr=subprocess.STDOUT, start_new_session=True, env=env, cwd=str(id_dir))
    end = time.time() + 10
    while time.time() < end:
        try:
            with open(port_file) as fh:
                port = int(fh.read().strip())
            os.unlink(port_file)
            return p.pid, port
        except (OSError, ValueError):
            if p.poll() is not None:
                break
            time.sleep(0.05)
    raise RuntimeError("the loopback gateway stub did not start")


def stop(pid):
    try:
        os.kill(int(pid), signal.SIGTERM)
    except (OSError, TypeError, ValueError):
        pass


def _main(argv):
    port_file, ttl = argv[0], int(argv[1])
    srv = serve_lamp_stub(0)
    tmp = port_file + ".tmp"
    with open(tmp, "w") as fh:
        fh.write("%d\n" % srv.server_address[1])
    os.replace(tmp, port_file)
    t = threading.Timer(ttl, srv.shutdown)
    t.daemon = True
    t.start()
    signal.signal(signal.SIGTERM, lambda *_: threading.Thread(target=srv.shutdown, daemon=True).start())
    srv.serve_forever()
    return 0


if __name__ == "__main__":
    sys.exit(_main(sys.argv[1:]))
