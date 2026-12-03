"""The worker. One thread runs `step()` in a loop; tests call `step()` directly.

Each step does, in order, whatever is due:
1. validate  pending roots: fetch the root from X's free embed endpoint (no API cost) and require the %x root
             rule (the text is exactly `groundwire`, not a reply). That fixes the thread's author.
2. backfill  newly valid roots: one full-archive search of `conversation_id:<root> from:<author>`.
3. poll      every `interval`: recent search over all ready roots, batched with OR, from the last poll start
             minus `overlap` (X's search index lags; posts are deduplicated by id, so overlap costs nothing new).
             If the last good poll is older than RECENT_SAFE, the catch-up uses full-archive search instead.
A daily read cap stops all paid work; a 429 pauses it until X's reset time; a rejected token pauses it 5 minutes.
"""
import logging
import time
from datetime import datetime, timezone

from xgw import codec, xapi

from .store import now_ms
from .xclient import XError

log = logging.getLogger("xrpc")

DAY = 86400000
RECENT_SAFE = int(6.5 * DAY)        # recent search covers 7 days; keep a margin
SNOWFLAKE_EPOCH = 1288834974657


def snowflake_ms(pid):
    return (pid >> 22) + SNOWFLAKE_EPOCH


def iso_ms(s):
    """X's `created_at` (UTC, with or without milliseconds) -> unix ms, or None."""
    for fmt in ("%Y-%m-%dT%H:%M:%S.%fZ", "%Y-%m-%dT%H:%M:%SZ"):
        try:
            return int(datetime.strptime(s, fmt).replace(tzinfo=timezone.utc).timestamp() * 1000)
        except (TypeError, ValueError):
            pass
    return None


SUFFIX = " is:reply -is:retweet"           # replies only: the root itself is never billed again


def clause(root, author):
    return "(conversation_id:%d from:%d)" % (root, author)


def batches(pairs, query_max):
    """Group (root, author) pairs into OR queries no longer than query_max characters."""
    suffix = SUFFIX
    out, cur = [], []
    for p in pairs:
        trial = cur + [p]
        q = "(" + " OR ".join(clause(*x) for x in trial) + ")" + suffix
        if cur and len(q) > query_max:
            out.append(cur)
            cur = [p]
        else:
            cur = trial
    if cur:
        out.append(cur)
    return [("(" + " OR ".join(clause(*x) for x in b) + ")" + suffix, b) for b in out]


class Node:
    def __init__(self, store, client, synd_base=None, interval=60, overlap=900, query_max=512,
                 daily_cap=20000, invalid_ttl=3600):
        self.store, self.client, self.synd_base = store, client, synd_base
        self.interval = interval * 1000
        self.overlap = overlap * 1000
        self.query_max = query_max
        self.daily_cap = daily_cap
        self.invalid_ttl = invalid_ttl * 1000
        self.started = now_ms()

    # ---- budget and pauses ------------------------------------------------------------------------------
    def _day(self):
        return time.strftime("%Y-%m-%d", time.gmtime())

    def reads_today(self):
        return self.store.geti("reads:" + self._day())

    def _spent(self, n):
        if n:
            k = "reads:" + self._day()
            self.store.put(k, self.store.geti(k) + n)

    def budget_ok(self):
        return self.reads_today() < self.daily_cap

    def paused(self):
        return self.store.geti("pause_until") > now_ms()

    def _x_failed(self, e):
        self.store.put("x_error", "%s: %s" % (e.kind, e))
        self.store.put("x_error_at", now_ms())
        if e.kind == "rate":
            self.store.put("pause_until", e.until)
        elif e.kind == "auth":
            self.store.put("pause_until", now_ms() + 300000)
        log.warning("X API: %s", e)

    def _search(self, query, start_ms, full):
        before = self.client.reads
        try:
            res = self.client.search(query, start_ms, full=full)
        finally:
            self._spent(self.client.reads - before)
        self.store.put("x_error", "")
        return res

    # ---- the three jobs ---------------------------------------------------------------------------------
    def validate(self):
        for root in self.store.roots_in("pending", due_by=now_ms()):
            kind, val = xapi.fetch(root, base=self.synd_base)
            r = self.store.root(root)
            if kind == "post":
                if val["parent"] is not None:
                    self.store.set_root(root, state="invalid", reason="root-is-a-reply")
                elif not codec.has_groundwire(val["text"]):
                    self.store.set_root(root, state="invalid", reason="root-text")
                else:
                    created = iso_ms(val.get("created") or "") or snowflake_ms(root)
                    self.store.set_root(root, state="backfill", author=val["author"], created=created,
                                        reason=None, tries=0, next_try=0)
                    log.info("root %d valid, author %d", root, val["author"])
            elif kind == "gone" or kind == "junk":
                self.store.set_root(root, state="invalid", reason="root-%s" % val)
            else:                                            # retry: X did not answer
                tries = r["tries"] + 1
                if tries >= 8:
                    self.store.set_root(root, state="invalid", reason="root-unreachable", tries=tries)
                else:
                    self.store.set_root(root, tries=tries, reason="retry:%s" % val,
                                        next_try=now_ms() + min(300000, 2000 * (2 ** tries)))

    def backfill(self):
        for root in self.store.roots_in("backfill", due_by=now_ms()):
            if self.paused() or not self.budget_ok():
                return
            r = self.store.root(root)
            start = max(r["created"] - 60000, iso_ms("2006-03-21T00:00:01Z"))
            try:
                posts = self._search(clause(root, r["author"]) + SUFFIX, start, full=True)
            except XError as e:
                self._x_failed(e)
                self.store.set_root(root, tries=r["tries"] + 1, reason="backfill:%s" % e.kind,
                                    next_try=now_ms() + 60000)
                return
            self._keep(posts, {root: r["author"]})
            self.store.set_root(root, state="ready", reason=None, tries=0)
            log.info("root %d backfilled", root)

    def poll(self, force=False):
        last = self.store.geti("poll_start")
        t = now_ms()
        if not force and t - last < self.interval:
            return
        pairs = self.store.ready_roots()
        if not pairs or self.paused() or not self.budget_ok():
            return
        start = last - self.overlap if last else t - self.overlap
        full = t - start > RECENT_SAFE
        authors = dict(pairs)
        for query, _ in batches(pairs, self.query_max):
            try:
                posts = self._search(query, start, full=full)
            except XError as e:
                self._x_failed(e)
                return                                       # poll_start not advanced: the window is retried
            self._keep(posts, authors)
        self.store.put("poll_start", t)
        self.store.put("poll_ok", now_ms())

    def _keep(self, posts, authors):
        rows = []
        for p in posts:
            root = p["conversation"]
            if root not in authors or p["author"] != authors[root] or p["id"] == root:
                continue                                     # never trust the query alone
            rows.append((p["id"], root, p["parent"], codec.parse_event(p["text"]) is not None))
        n = self.store.add_posts(rows)
        if n:
            log.info("%d new posts", n)

    def step(self, force_poll=False):
        self.store.expire_invalid(now_ms() - self.invalid_ttl)
        self.validate()
        self.backfill()
        self.poll(force=force_poll)

    def run(self, stop):
        while not stop.is_set():
            try:
                self.step()
            except Exception:
                log.exception("worker step failed")
            stop.wait(1.0)
