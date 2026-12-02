"""Shared pieces of the Python tests: the vectors, a throwaway XGW_HOME, an in-process CLI runner, a fake
release (tests/fakevere.py standing in for gw-vere) and two pre-mined TEST-ONLY identities."""
import contextlib
import glob
import io
import json
import os
import shutil
import stat
import sys
import tempfile

from xgw import cli, codec, keys, mnemonym, obphon, release

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TESTS = os.path.join(REPO, "tests")
TOOLS = os.path.join(REPO, "tools")
VECTORS = os.path.join(REPO, "vectors", "vectors.json")
FIXTURES = os.path.join(REPO, "vectors", "fixtures")
with open(VECTORS, encoding="utf-8") as _fh:
    V = json.load(_fh)

#  TEST-ONLY key material: seeds mined once under ~daplyd for the first two root ids a mock directory hands
#  out (2000000000000000000 and ...222), so the CLI tests run the real post-mining checks without mining.
TEST_SEEDS = {
    2000000000000000000: (0xafcb0a9314fdb85535c7fae1d825660165c6d38504e5aa370b9ef2fd29a9ef73,
                          0xb8e8fc60267198cf5ede872042e7216e4ea84933138bbc6adef6ac2f118a34a3),
    2000000000000000222: (0xf4bff944b87ee60d71ec854c27566756382091ba4d29aa42a17bfc235b1ae557,
                          0x19526e2ec0984f37aed8cb78c775b1c74f17ba34742b0e97c4ae65a24e61474),
}


def hx(s):
    return int(s, 16)


def test_identity(root):
    """(ring without xtr, who, nym, ugn, cry) of a pre-mined test identity."""
    sgn, cry_seed = TEST_SEEDS[root]
    dat = codec.make_dat(1, root)
    ring = keys.make_ring(sgn, cry_seed, dat, 0)
    ugn, cry = keys.seed_pub(sgn), keys.seed_pub(cry_seed)
    who = codec.fig(ugn, dat)
    return ring, who, mnemonym.nym_of(who), ugn, cry


def fake_miner(dat, star, budget_s, workers=1):
    """Stands in for miner.mine_python in CLI tests: hands back the pre-mined ring for this dat."""
    for root in TEST_SEEDS:
        if codec.make_dat(1, root) == dat:
            ring, who, _, _, _ = test_identity(root)
            return (ring, who, 1)
    return None


def find_eval():
    """A real `urbit` / `gw-vere` for the kernel cross-checks, or None (those tests then skip)."""
    cands = [os.environ.get("XGW_EVAL"), shutil.which("urbit"), shutil.which("gw-vere")]
    cands += sorted(glob.glob(os.path.join(os.path.dirname(REPO), "vere", "zig-out", "*", "urbit")))
    for c in cands:
        if c and os.path.isfile(c) and os.access(c, os.X_OK):
            return c
    return None


class Home:
    """A temporary XGW_HOME with the environment pointed at it; restores everything on exit."""

    def __init__(self, fake_release=True, **env):
        self.env = env
        self.fake_release = fake_release

    def __enter__(self):
        self.dir = os.path.realpath(tempfile.mkdtemp(prefix="xgw-test-"))
        self.home = os.path.join(self.dir, "home")
        self.saved = dict(os.environ)
        for k in ("XGW_X_BASE", "XGW_MOCK_DIR", "XGW_RELEASE_URL", "XGW_EVAL"):
            os.environ.pop(k, None)
        os.environ["XGW_HOME"] = self.home
        os.environ.update(self.env)
        self.outputs = []
        if self.fake_release:
            install_fake_release(self.home)
        return self

    def __exit__(self, *exc):
        os.environ.clear()
        os.environ.update(self.saved)
        shutil.rmtree(self.dir, ignore_errors=True)

    def run(self, *argv):
        """Run one xgw command in-process -> (exit code, XGW-RESULT dict, all stdout)."""
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            code = cli.main([str(a) for a in argv])
        out = buf.getvalue()
        self.outputs.append(out)
        lines = out.strip().splitlines()
        assert lines and lines[-1].startswith("XGW-RESULT "), "no XGW-RESULT line: %r" % out[-300:]
        return code, json.loads(lines[-1][len("XGW-RESULT "):]), out

    def id_dir(self, root):
        return os.path.join(self.home, "ids", str(root))


def install_fake_release(home):
    d = os.path.join(home, "release", release.PIN_TAG)
    os.makedirs(d)
    os.chmod(home, 0o700)
    with open(os.path.join(d, "gw-vere"), "w") as fh:
        fh.write("#!%s\nimport sys\nsys.dont_write_bytecode = True\nsys.path[:0] = [%r, %r]\n"
                 "import fakevere\nsys.exit(fakevere.main())\n" % (sys.executable, TOOLS, TESTS))
    os.chmod(os.path.join(d, "gw-vere"), 0o755)
    with open(os.path.join(d, "gw-base.pill"), "w") as fh:
        fh.write("not a pill\n")
    return d


def mode(path):
    return stat.S_IMODE(os.stat(path).st_mode)


def slurp(path, binary=False):
    with open(path, "rb" if binary else "r", **({} if binary else {"encoding": "utf-8"})) as fh:
        return fh.read()
