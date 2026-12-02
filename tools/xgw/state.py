"""One identity on disk (CONTRACT 5.3): ids/<root id>/{state.json, secret/, pier/, ...} and the `current` link.

state.json holds public facts and the stage, NEVER key material: `save` refuses unknown keys and any value
that looks like a ring or a feed.  One flock per identity.
"""
import fcntl
import json
import os
from contextlib import contextmanager

from . import paths
from .paths import XgwError

STAGES = ["rooted", "mined", "attested", "booting", "up", "installed", "revoked"]
#  the contract's keys, then the bookkeeping this tooling adds (deviations-python.md)
KEYS = ["root_id", "author_id", "screen_name", "who", "nym", "pass_hex", "dat_hex", "life", "rift", "events",
        "fief", "stage", "release_tag", "http_port", "ames_port", "mock", "x_base", "breach",
        "mock_dir", "stub", "desk", "public_http", "revoked_from"]


def _no_secret(v, key=""):
    if isinstance(v, dict):
        for k, x in v.items():
            _no_secret(x, k)
    elif isinstance(v, list):
        for x in v:
            _no_secret(x, key)
    elif isinstance(v, str):
        if v.startswith("0w") and len(v) > 40:
            raise RuntimeError("refusing to store a @uw value in state.json (%s)" % key)
        if key != "pass_hex" and v.startswith("0x") and len(v) > 140:
            raise RuntimeError("refusing to store a long atom in state.json (%s)" % key)


class Identity:
    def __init__(self, root_id):
        self.root_id = int(root_id)
        self.dir = paths.id_dir(self.root_id)
        self.s = {}

    # ---- places
    @property
    def state_file(self): return self.dir / "state.json"
    @property
    def secret(self): return self.dir / "secret"
    @property
    def ring(self): return self.secret / "ring.uw"
    @property
    def ring_next(self): return self.secret / "ring.next.uw"
    @property
    def boot_feed(self): return self.secret / "boot.feed"
    @property
    def pier(self): return self.dir / "pier"
    @property
    def vere_log(self): return self.dir / "vere.log"
    @property
    def vere_pid(self): return self.dir / "vere.pid"
    @property
    def gateway_log(self): return self.dir / "gateway.log"
    @property
    def spawn_text(self): return self.dir / "post-spawn.txt"

    def breach_text(self, n):
        return self.dir / ("post-breach-%d.txt" % n)

    def ring_life(self, n):
        return self.secret / ("ring.life%d.uw" % n)

    # ---- state
    def exists(self):
        return self.state_file.exists()

    def create(self):
        paths.ensure_dir(self.dir)
        paths.ensure_dir(self.secret)
        return self

    def load(self):
        try:
            with open(self.state_file, "r", encoding="utf-8") as fh:
                self.s = json.load(fh)
        except FileNotFoundError:
            raise XgwError("no identity for root %d under %s" % (self.root_id, paths.home()), 1,
                           next_step="xgw begin --root-url <URL of your root post>") from None
        except ValueError:
            raise XgwError("state.json of identity %d is not readable JSON" % self.root_id, 1) from None
        return self

    def save(self):
        for k in self.s:
            if k not in KEYS:
                raise RuntimeError("unknown state key %r" % k)
        _no_secret(self.s)
        paths.ensure_dir(self.dir)
        paths.ensure_dir(self.secret)
        paths.write_private(self.state_file, json.dumps(self.s, indent=1, sort_keys=True) + "\n")

    def get(self, k, default=None):
        return self.s.get(k, default)

    @property
    def stage(self):
        return self.s.get("stage", "")

    def at_least(self, stage):
        return self.stage in STAGES and STAGES.index(self.stage) >= STAGES.index(stage)

    @contextmanager
    def lock(self):
        paths.ensure_dir(self.dir)
        fd = os.open(str(self.dir / "lock"), os.O_RDWR | os.O_CREAT, 0o600)
        try:
            try:
                fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except OSError:
                raise XgwError("another xgw command is running for this identity", 4,
                               next_step="run the same command again when it has finished") from None
            yield self
        finally:
            try:
                fcntl.flock(fd, fcntl.LOCK_UN)
            finally:
                os.close(fd)


def set_current(root_id):
    link = paths.current_link()
    tmp = link.with_name(".current.tmp")
    try:
        os.unlink(tmp)
    except OSError:
        pass
    os.symlink(os.path.join("ids", str(int(root_id))), tmp)
    os.replace(tmp, link)


def resolve(id_arg="current"):
    """`current` or a root id -> a loaded Identity."""
    if id_arg in (None, "", "current"):
        link = paths.current_link()
        try:
            name = os.path.basename(os.readlink(link))
        except OSError:
            raise XgwError("no current identity under %s" % paths.home(), 1,
                           next_step="xgw begin --root-url <URL of your root post>") from None
    else:
        name = str(id_arg)
    if not name.isdigit():
        raise XgwError("--id takes a root post id (digits) or `current`", 2)
    return Identity(int(name)).load()
