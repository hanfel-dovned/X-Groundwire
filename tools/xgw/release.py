"""The pinned Groundwire release: download, sha256 against the pin, safe extract (CONTRACT 5.1, 5.2 `setup`).

Provenance: the fetch / verify / unpack steps of groundwire `causeway/desktop/gw/release.py`, re-implemented
compactly.  Unlike `gw` this never follows "latest": one tag is pinned here, with one digest per platform,
and anything else needs BOTH `--tag T` and `--sha256 H`.
"""
import hashlib
import os
import re
import shutil
import tarfile
import tempfile
import urllib.request
from pathlib import Path

from . import paths
from .paths import XgwError

PIN_TAG = "groundwire-alpha-2026.12.1"
PINS = {
    "macos-aarch64": "bc34528bc4c5a5d9745d0094cb942c337428745a63741cd5b16ed65fcf748aa1",
    "linux-x86_64": "306210bd13a1c729dc0f5668b40370ed7bb53f344036bcc0ad9b770818d4b275",
    "linux-aarch64": "cf6ab4335bc312b6e8809d74fbde1eccb4ac429814bba1676a57c07828c364ce",
}
URL = "https://github.com/gwbtc/release/releases/download/%s/groundwire-%s.tar.gz"
NEED = ("gw-vere", "gw-base.pill")
_TAG = re.compile(r"[A-Za-z0-9][A-Za-z0-9._-]{0,80}\Z")


def release_dir(tag=None):
    return paths.release_root() / (tag or PIN_TAG)


def installed(tag=None):
    d = release_dir(tag)
    return all((d / n).exists() for n in NEED)


def _need(tag, name, what):
    f = release_dir(tag) / name
    if not f.exists():
        raise XgwError("the Groundwire release (%s) is not installed: no %s" % (tag or PIN_TAG, what), 1,
                       next_step="xgw setup")
    return f


def vere_bin(tag=None): return _need(tag, "gw-vere", "runtime")
def pill(tag=None): return _need(tag, "gw-base.pill", "pill")
def miner_bin(tag=None): return _need(tag, "comet_miner", "comet_miner")


def expected_sha(tag, plat, sha256=None):
    """The digest a tarball must have.  The pin, or an explicit --tag + --sha256 pair; nothing else."""
    if (tag is None) != (sha256 is None):
        raise XgwError("--tag and --sha256 go together (the pinned release needs neither)", 2)
    if tag is None:
        if plat not in PINS:
            raise XgwError("no pinned release build for this platform (%s)" % plat, 1)
        return PIN_TAG, PINS[plat]
    if not _TAG.match(tag):
        raise XgwError("--tag is not a release tag", 2)
    sha256 = sha256.lower()
    if not re.match(r"[0-9a-f]{64}\Z", sha256):
        raise XgwError("--sha256 takes 64 hex digits", 2)
    return tag, sha256


def sha256_of(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def download(url, out, timeout=60):
    part = Path(str(out) + ".part")
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "xgw"})
        with urllib.request.urlopen(req, timeout=timeout) as r, open(part, "wb") as fh:
            shutil.copyfileobj(r, fh, 1 << 20)
        os.replace(part, out)
    except Exception as e:
        try:
            os.unlink(part)
        except OSError:
            pass
        raise XgwError("download failed (%s): %s" % (e.__class__.__name__, url), 1,
                       next_step="check the network (github.com must be reachable), then xgw setup") from None
    return out


def safe_extract(tarball, dest):
    """Extract regular files and directories only, all strictly inside dest."""
    dest = Path(dest)
    base = dest.resolve()
    with tarfile.open(tarball, "r:gz") as tf:
        members = tf.getmembers()
        for m in members:
            target = (dest / m.name).resolve()
            if target != base and base not in target.parents:
                raise XgwError("release tarball member escapes the destination: %r" % m.name, 1)
            if not (m.isfile() or m.isdir()):
                raise XgwError("release tarball holds a link or special file: %r" % m.name, 1)
        for m in members:
            m.mode &= 0o755
            try:
                tf.extract(m, dest, filter="data")
            except TypeError:                                   # Python without extraction filters
                tf.extract(m, dest)


def install(tag=None, sha256=None, url=None, plat=None):
    """Fetch, verify, unpack into release/<tag>/.  Idempotent.  Returns {tag, platform, sha256, dir}."""
    plat = plat or paths.platform_tag()
    if plat is None:
        raise XgwError("no Groundwire release build for this OS / CPU "
                       "(macOS arm64, Linux x86_64 and Linux arm64 only; WSL2 counts as Linux)", 1)
    tag, want = expected_sha(tag, plat, sha256)
    dest = release_dir(tag)
    marker = dest / ".sha256"
    info = {"tag": tag, "platform": plat, "sha256": want, "dir": str(dest)}
    if installed(tag) and marker.exists() and marker.read_text().strip() == want:
        return info
    tarball = paths.dl_dir() / ("%s-groundwire-%s.tar.gz" % (tag, plat))
    if not (tarball.exists() and sha256_of(tarball) == want):
        download(url or os.environ.get("XGW_RELEASE_URL") or (URL % (tag, plat)), tarball)
    got = sha256_of(tarball)
    if got != want:
        os.unlink(tarball)
        raise XgwError("sha256 mismatch: expected %s, got %s; the download was deleted" % (want, got), 1,
                       next_step="xgw setup (again); if it repeats, stop: the release asset changed")
    tmp = Path(tempfile.mkdtemp(prefix=".unpack-", dir=str(paths.release_root())))
    try:
        safe_extract(tarball, tmp)
        if not (tmp / "gw-vere").exists():
            tops = [d for d in tmp.iterdir() if d.is_dir()]
            if len(tops) == 1 and (tops[0] / "gw-vere").exists():
                for item in list(tops[0].iterdir()):
                    shutil.move(str(item), str(tmp / item.name))
                tops[0].rmdir()
        for n in NEED:
            if not (tmp / n).exists():
                raise XgwError("the release tarball has no %s in it" % n, 1)
        for n in ("gw-vere", "comet_miner"):
            if (tmp / n).exists():
                os.chmod(tmp / n, 0o755)
        (tmp / ".sha256").write_text(want + "\n")
        if dest.exists():
            shutil.rmtree(dest)
        os.replace(tmp, dest)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    return info
