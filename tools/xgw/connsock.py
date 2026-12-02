"""Client for a vere pier's control socket (<pier>/.urb/conn.sock).

newt-framed jam (vere pkg/vere/io/conn.c):  request = [rid %fyrd|%peek ...],  response = [rid tag data].
Provenance: a compact re-implementation of groundwire `causeway/desktop/gw/connsock.py`.  Kept from it:
connecting by a path RELATIVE to the pier (AF_UNIX paths are capped near 104 bytes on macOS and a comet's
pier path passes that), and always reading the whole reply before closing (a client that hangs up mid-reply
crashed the king on runtimes without the conn fix).
"""
import os
import socket
import threading
from pathlib import Path

from . import noun as N

SPIDER_BEAMS = N.nlist([N.path("sur", "spider", "hoon"), N.path("lib", "strandio", "hoon")])
_CWD_LOCK = threading.Lock()


class ConnError(RuntimeError):
    pass


class GoofError(ConnError):
    """The strand crashed on the ship.  .mote is the error term, .lines any %leaf text of the trace."""

    def __init__(self, goof):
        self.mote, self.lines = "", []
        try:
            self.mote = N.from_cord(goof[0])
            for tank in N.list_iter(goof[1]):
                if isinstance(tank, tuple) and tank[0] == N.tas("leaf"):
                    self.lines.append(N.from_tape(tank[1]))
        except Exception:
            pass
        ConnError.__init__(self, "strand failed: %%%s %s" % (self.mote, " | ".join(self.lines[:6])))


class ConnSock:
    def __init__(self, pier, timeout=60.0):
        self.pier = Path(pier)
        self.sock_path = self.pier / ".urb" / "conn.sock"
        self.timeout = timeout
        self._rid = 0

    def alive(self):
        return self.sock_path.exists()

    def _roundtrip(self, request):
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.settimeout(self.timeout)
        try:
            with _CWD_LOCK:
                cwd = os.getcwd()
                try:
                    os.chdir(self.pier)
                    s.connect(os.path.join(".urb", "conn.sock"))
                finally:
                    os.chdir(cwd)
            s.sendall(N.newt_encode(request))
            head = self._recvn(s, 5)
            if head[0] != 0:
                raise ConnError("bad newt tag")
            payload = self._recvn(s, int.from_bytes(head[1:5], "little"))
        except (OSError, socket.timeout) as e:
            raise ConnError("conn.sock: %s" % e.__class__.__name__) from None
        finally:
            s.close()
        try:
            return N.cue(payload)
        except ValueError:
            raise ConnError("conn.sock: unreadable reply") from None

    @staticmethod
    def _recvn(s, n):
        buf = b""
        while len(buf) < n:
            chunk = s.recv(n - len(buf))
            if not chunk:
                raise ConnError("conn.sock closed mid-message")
            buf += chunk
        return buf

    def fyrd(self, desk, name, out_mark, in_mark, in_noun):
        """Run a thread; return its product noun, or raise GoofError / ConnError."""
        self._rid += 1
        req = (self._rid, (N.tas("fyrd"), (N.tas(desk), (N.tas(name), (N.tas(out_mark), (N.tas(in_mark), in_noun))))))
        resp = self._roundtrip(req)
        try:
            tag, data = resp[1]
        except (TypeError, ValueError):
            raise ConnError("conn.sock: malformed reply") from None
        if tag == N.tas("avow"):
            if isinstance(data, tuple) and data[0] == 0:
                return data[1][1]                      # [%& [mark noun]]
            raise GoofError(data[1] if isinstance(data, tuple) else data)
        raise ConnError("conn.sock: %%%s" % N.from_cord(tag) if isinstance(tag, int) else "conn.sock: bad reply")

    def khan_eval(self, hoon_body):
        """Evaluate a strand body (text producing form:m for m=(strand ,vase))."""
        return self.fyrd("base", "khan-eval", "noun", "ted-eval", (N.cord(hoon_body), SPIDER_BEAMS))
