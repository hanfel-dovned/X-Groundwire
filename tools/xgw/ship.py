"""One ship: its vere processes and the questions we ask it over conn.sock (CONTRACT 5.2, 5.4).

Provenance: the process handling and strand envelope of groundwire `causeway/desktop/gw/ship.py`,
re-implemented compactly, with three deliberate differences: the feed goes in by FILE (`-k`, never `-G`: argv
is world-readable), the boot gateway is a loopback stub, and the web server binds 127.0.0.1 unless asked.
"""
import json
import os
import re
import signal
import socket
import subprocess
import time
from pathlib import Path

from . import noun as N
from .connsock import ConnError, ConnSock, GoofError
from .paths import XgwError

LOOM = "32"
STRAND_HEAD = ("=/  m  (strand ,vase)\n"
               "^-  form:m\n"
               ";<  our=@p   bind:m  get-our\n"
               ";<  now=@da  bind:m  get-time\n")
#  log lines of a first boot that have one known meaning
LOG_HINTS = [
    ("dawn: invalid private keys", "the runtime refused the feed (dawn: invalid private keys)"),
    ("boot: feed has no usable keys", "the runtime refused the feed (no usable keys)"),
    ("bind: address already in use", "another process holds this ship's UDP or HTTP port"),
    ("curl: failed to fetch", "the runtime could not reach the boot gateway stub"),
]


def strand(body):
    return STRAND_HEAD + body.rstrip("\n") + "\n"


def boot_argv(vere, pill, who, http_port, ames_port, gateway, public_http=False, pier="pier",
              feed="secret/boot.feed"):
    """First boot, run with cwd = the identity directory.  The feed is a FILE (-k); never -G."""
    argv = [str(vere), "-t", "--loom", LOOM, "-c", pier, "-w", who.lstrip("~"), "-k", feed, "-B", str(pill),
            "--http-port", str(int(http_port))]
    if not public_http:
        argv += ["--http-ip", "127.0.0.1"]
    argv += ["-p", str(int(ames_port)), "--gateway", gateway, "-H", "urbit.org"]
    return argv


def restart_argv(vere, http_port, ames_port, public_http=False, pier="pier"):
    argv = [str(vere), "-t", "--loom", LOOM, "-p", str(int(ames_port)), "--http-port", str(int(http_port))]
    if not public_http:
        argv += ["--http-ip", "127.0.0.1"]
    return argv + [pier]


def _alive(pid):
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    except PermissionError:
        return True
    try:                                             # a zombie child of this very process is not running
        got, _ = os.waitpid(pid, os.WNOHANG)
        if got == pid:
            return False
    except ChildProcessError:
        pass
    return True


def _is_vere(pid):
    """Guard against pid reuse: the process must still look like the runtime we started."""
    try:
        out = subprocess.run(["ps", "-p", str(pid), "-o", "command="], capture_output=True, text=True,
                             timeout=10).stdout
    except Exception:
        return True
    return "vere" in out or "urbit" in out


def read_pid(idn):
    try:
        pid = int(Path(idn.vere_pid).read_text().strip())
    except (OSError, ValueError):
        return None
    return pid if pid > 1 else None


def running(idn):
    pid = read_pid(idn)
    return bool(pid and _alive(pid) and _is_vere(pid))


def start(idn, argv):
    """Spawn vere detached (own session, so king and serf share a process group); output -> vere.log."""
    if running(idn):
        raise XgwError("this identity's ship is already running", 1, next_step="xgw status")
    try:
        os.unlink(idn.pier / ".vere.lock")
    except OSError:
        pass
    fd = os.open(str(idn.vere_log), os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o600)
    try:
        p = subprocess.Popen(argv, stdin=subprocess.DEVNULL, stdout=fd, stderr=subprocess.STDOUT,
                             start_new_session=True, cwd=str(idn.dir))
    except OSError as e:
        raise XgwError("could not start the runtime (%s)" % e.__class__.__name__, 1, next_step="xgw doctor") from None
    finally:
        os.close(fd)
    Path(idn.vere_pid).write_text("%d\n" % p.pid)
    return p.pid


def stop(idn, grace=30):
    """SIGTERM the king, wait `grace` seconds, then SIGKILL king and serf (the event log is durable).
    True when nothing is left running."""
    pid = read_pid(idn)
    if not pid or not _alive(pid) or not _is_vere(pid):
        return True
    try:
        os.kill(pid, signal.SIGTERM)
    except OSError:
        pass
    end = time.time() + grace
    while _alive(pid) and time.time() < end:
        time.sleep(0.5)
    if _alive(pid):
        for kill in (lambda: os.killpg(pid, signal.SIGKILL), lambda: os.kill(pid, signal.SIGKILL)):
            try:
                kill()
            except OSError:
                pass
        end = time.time() + 10
        while _alive(pid) and time.time() < end:
            time.sleep(0.2)
    else:
        try:                                           # a serf left behind by a king that went first
            os.killpg(pid, signal.SIGKILL)
        except OSError:
            pass
    return not _alive(pid)


def http_port(idn):
    """The port the web server really bound, from pier/.http.ports; None before it is up."""
    try:
        lines = (idn.pier / ".http.ports").read_text().splitlines()
    except OSError:
        return None
    best = None
    for line in lines:
        f = line.split()
        if len(f) >= 3 and f[0].isdigit() and f[1] == "insecure":
            if f[2] == "public":
                return int(f[0])
            best = best or int(f[0])
    return best


def free_tcp_port(first, span=50):
    for port in range(first, first + span):
        s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        try:
            s.bind(("127.0.0.1", port))
            return port
        except OSError:
            continue
        finally:
            s.close()
    raise XgwError("no free HTTP port in %d..%d" % (first, first + span - 1), 1, next_step="xgw boot --http-port P")


def free_udp_port():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.bind(("0.0.0.0", 0))
        return s.getsockname()[1]
    finally:
        s.close()


def log_tail(idn, lines=15):
    from .miner import scrub
    try:
        with open(idn.vere_log, "rb") as fh:
            fh.seek(0, 2)
            size = fh.tell()
            fh.seek(max(0, size - 16384))
            text = fh.read().decode("utf-8", "replace")
    except OSError:
        return []
    return [l.rstrip("\r") for l in scrub(text).splitlines() if l.strip()][-lines:]


def log_hint(idn):
    text = "\n".join(log_tail(idn, 200))
    for needle, msg in LOG_HINTS:
        if needle in text:
            return msg
    return None


class Ship:
    def __init__(self, idn):
        self.idn = idn
        self.pier = idn.pier

    def conn(self, timeout=60.0):
        return ConnSock(self.pier, timeout=max(1.0, timeout))

    def khan(self, body, timeout=60.0):
        """Run a strand body with `our` and `now` bound; returns the product noun."""
        return self.conn(timeout).khan_eval(strand(body))

    def answers(self, timeout=20.0):
        if not self.conn().alive():
            return False
        try:
            return self.khan("(pure:m !>('ok'))", timeout) == N.cord("ok")
        except ConnError:
            return False

    def our(self, timeout=30.0):
        return N.text_of(self.khan("(pure:m !>((scot %p our)))", timeout))

    def zuse(self, timeout=30.0):
        return self.khan("(pure:m !>(zuse))", timeout)

    def desks(self, timeout=30.0):
        r = self.khan("(pure:m !>(~(tap in .^((set desk) %cd /(scot %p our)/base/(scot %da now)))))", timeout)
        return [N.from_cord(d) for d in N.list_iter(r)]

    def aeon(self, desk, timeout=30.0):
        return self.khan("(pure:m !>(ud:.^(cass:clay %%cw /(scot %%p our)/%s/(scot %%da now))))" % desk, timeout)

    def agent_running(self, dude, timeout=30.0):
        return self.khan("(pure:m !>(.^(? %%gu /(scot %%p our)/%s/(scot %%da now)/$)))" % dude, timeout) == 0

    def poke(self, agent, mark, vase_expr, timeout=60.0):
        """Poke a local agent and wait for the ack.  The ack says the poke arrived, nothing more."""
        self.khan(";<  ~  bind:m  (poke-our %%%s %%%s %s)\n(pure:m !>('ok'))" % (agent, mark, vase_expr), timeout)

    def poke_x(self, noun_expr, timeout=60.0):
        self.poke("x", "noun", "!>(%s)" % noun_expr, timeout)

    def scry_loob(self, path, timeout=30.0):
        """A `?` from the agent: /x/<path>/noun."""
        return self.khan("(pure:m !>(.^(? %%gx /(scot %%p our)/x/(scot %%da now)/%s/noun)))" % path, timeout) == 0

    def scry_json(self, path, timeout=30.0):
        """A json scry of the agent, encoded on the ship, decoded here: /x/<path>/json."""
        r = self.khan("(pure:m !>((en:json:html .^(json %%gx /(scot %%p our)/x/(scot %%da now)/%s/json))))" % path,
                      timeout)
        try:
            return json.loads(N.text_of(r))
        except ValueError:
            raise ConnError("the agent's /%s answer is not JSON" % path) from None

    def code(self, timeout=30.0):
        r = self.khan("(pure:m !>((scot %p .^(@p %j /(scot %p our)/code/(scot %da now)/(scot %p our)))))", timeout)
        m = re.search(r"[a-z]{6}(-[a-z]{6}){3}", N.text_of(r))
        return m.group(0) if m else ""

    def hi(self, ship, secs=60):
        """helm-hi to another ship; the strand itself gives up after `secs` (never hang up on the runtime)."""
        self.khan(";<  ~  bind:m  ((set-timeout ,~) ~s%d (poke [%s %%hood] %%helm-hi !>('')))\n(pure:m !>('ok'))"
                  % (secs, ship), secs + 20)


def wait_up(idn, who, deadline):
    """True when the ship answers and is `who`.  False = not yet.  Raises XgwError on a known failure."""
    sh = Ship(idn)
    while True:
        left = deadline - time.time()
        if sh.conn().alive() and sh.answers(min(20.0, max(2.0, left))):
            try:
                our = sh.our(min(30.0, max(2.0, left)))
            except ConnError:
                our = None
            if our is not None:
                if our != who:
                    raise XgwError("THE SHIP THAT CAME UP IS NOT THE ONE MINED (it says it is %s). "
                                   "Nothing was deleted" % our, 1, next_step="xgw stop, then ask for help")
                return True
        hint = log_hint(idn)
        if hint and not running(idn):
            raise XgwError(hint, 1, next_step="see vere.log in the identity directory")
        if not running(idn):
            tail = log_tail(idn, 15)
            raise XgwError("the runtime exited during boot. Last log lines: " + " | ".join(tail), 1,
                           next_step="see vere.log in the identity directory")
        if time.time() + 2 >= deadline:
            return False
        time.sleep(2)


__all__ = ["Ship", "strand", "boot_argv", "restart_argv", "start", "stop", "running", "wait_up", "http_port",
           "ConnError", "GoofError"]
