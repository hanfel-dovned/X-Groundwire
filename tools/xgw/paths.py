"""Where things live (CONTRACT 5.3).  XGW_HOME is never inside the repo; secrets are 0600 in 0700 dirs."""
import os
import platform
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
PKG = Path(__file__).resolve().parent


class XgwError(Exception):
    """A failure with everything the XGW-RESULT line needs.  code: 1 failure, 2 usage, 3 human, 4 run again."""

    def __init__(self, error, code=1, next_step="", human_action=None, **extra):
        Exception.__init__(self, error)
        self.error = error
        self.code = code
        self.next_step = next_step
        self.human_action = human_action
        self.extra = extra


def home():
    h = Path(os.environ.get("XGW_HOME") or (Path.home() / ".x-groundwire")).expanduser().resolve()
    try:
        h.relative_to(REPO)
    except ValueError:
        return h
    raise XgwError("XGW_HOME (%s) is inside the repo; keys must never live in a working tree" % h, 2,
                   next_step="unset XGW_HOME or point it outside the repo")


def ensure_dir(p, mode=0o700):
    p = Path(p)
    p.mkdir(parents=True, exist_ok=True)
    try:
        os.chmod(p, mode)
    except OSError:
        pass
    return p


def ensure_home():
    return ensure_dir(home())


def ids_dir():
    return ensure_dir(ensure_home() / "ids")


def id_dir(root_id):
    return ids_dir() / str(int(root_id))


def release_root():
    return ensure_dir(ensure_home() / "release")


def dl_dir():
    return ensure_dir(ensure_home() / "dl")


def current_link():
    return home() / "current"


def platform_tag():
    """macos-aarch64 | linux-x86_64 | linux-aarch64, or None (no release build)."""
    sysname = platform.system().lower()
    mach = platform.machine().lower()
    arch = {"arm64": "aarch64", "aarch64": "aarch64", "x86_64": "x86_64", "amd64": "x86_64"}.get(mach)
    if sysname == "darwin" and arch == "aarch64":
        return "macos-aarch64"
    if sysname == "linux" and arch in ("aarch64", "x86_64"):
        return "linux-" + arch
    return None


def write_private(path, data, mode=0o600):
    """Atomic write with the mode set BEFORE any byte lands (no window with wider permissions)."""
    path = Path(path)
    if isinstance(data, str):
        data = data.encode("utf-8")
    fd, tmp = tempfile.mkstemp(prefix=".tmp-", dir=str(path.parent))
    try:
        os.fchmod(fd, mode)
        with os.fdopen(fd, "wb") as fh:
            fh.write(data)
            fh.flush()
            os.fsync(fh.fileno())
        os.replace(tmp, path)
    except BaseException:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise
    return path
