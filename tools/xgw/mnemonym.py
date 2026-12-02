"""Mnemonyms: the word form of a comet name (SPEC 2.4).  Encode only.

Provenance: the encoder of gwbtc/mnemonyms as vendored in groundwire `causeway/desktop/vendor/mnemonyms.py`
(to_nym, tweaked form, 128 bits), re-implemented compactly; `wordlist.txt` is that project's english list
(2048 words, sha256 8f66624d5b64c6d9927abda0a76da8896cc4ff610ed5b9a9f0bd58c1615ef8da), byte-identical to
desk `fil/wordlists/english.txt`.
"""
import hashlib
from pathlib import Path

from .codec import TLD_WORDS

WORDLIST_SHA256 = "8f66624d5b64c6d9927abda0a76da8896cc4ff610ed5b9a9f0bd58c1615ef8da"
_WORDS = None
_TLD = frozenset(TLD_WORDS)


def words():
    global _WORDS
    if _WORDS is None:
        raw = (Path(__file__).resolve().parent / "wordlist.txt").read_bytes()
        if hashlib.sha256(raw).hexdigest() != WORDLIST_SHA256:
            raise RuntimeError("tools/xgw/wordlist.txt is not the pinned word list")
        w = raw.decode("ascii").split()
        if len(w) != 2048:
            raise RuntimeError("word list must hold 2048 words")
        _WORDS = w
    return _WORDS


def nym_of(who):
    """The mnemonym of a 128-bit comet name, or None if `who` is not a comet."""
    if not isinstance(who, int) or not (who >> 64) or who >> 128:
        return None
    data = who.to_bytes(16, "big")
    bits = (who << 4) | (hashlib.sha256(data).digest()[0] >> 4)        # 128 data bits + 4 checksum bits
    idx = [(bits >> (11 * (11 - i))) & 0x7ff for i in range(12)]
    while idx and idx[0] == 0:
        idx.pop(0)
    wl = words()
    return "." + ".".join(wl[i] for i in idx)


def has_tld_word(nym):
    """True if a word of the nym is also a top-level domain: X's linkifier could then rewrite the post text."""
    return any(w in _TLD for w in nym.split(".") if w)
