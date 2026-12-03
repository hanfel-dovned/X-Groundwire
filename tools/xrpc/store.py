"""The node's database (sqlite3, one file). All ids are signed 64-bit integers in the database and decimal strings
on the wire. `seq` numbers the change feed: every post the node ever learns gets the next one, never reused."""
import sqlite3
import threading
import time

SCHEMA = """
CREATE TABLE IF NOT EXISTS roots (
  root      INTEGER PRIMARY KEY,
  author    INTEGER,
  created   INTEGER,              -- root post time, unix ms
  state     TEXT NOT NULL,        -- pending | backfill | ready | invalid
  reason    TEXT,                 -- why invalid, or the last transient error
  tries     INTEGER NOT NULL DEFAULT 0,
  next_try  INTEGER NOT NULL DEFAULT 0,
  added     INTEGER NOT NULL,
  updated   INTEGER NOT NULL,
  asked     INTEGER NOT NULL      -- last time a client asked about it
);
CREATE TABLE IF NOT EXISTS posts (
  id      INTEGER PRIMARY KEY,
  root    INTEGER NOT NULL,
  parent  INTEGER,
  event   INTEGER NOT NULL,       -- 1 if the text parses as `<op> <nym> <data>` (a hint; verifiers re-check)
  seq     INTEGER NOT NULL UNIQUE,
  seen    INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS posts_root ON posts(root);
CREATE TABLE IF NOT EXISTS meta (k TEXT PRIMARY KEY, v TEXT NOT NULL);
"""


def now_ms():
    return int(time.time() * 1000)


class Store:
    def __init__(self, path):
        self.lock = threading.Lock()
        self.db = sqlite3.connect(path, check_same_thread=False, isolation_level=None)
        self.db.execute("PRAGMA journal_mode=WAL")
        self.db.executescript(SCHEMA)

    # ---- meta -------------------------------------------------------------------------------------------
    def get(self, k, default=None):
        with self.lock:
            r = self.db.execute("SELECT v FROM meta WHERE k=?", (k,)).fetchone()
        return r[0] if r else default

    def put(self, k, v):
        with self.lock:
            self.db.execute("INSERT INTO meta(k,v) VALUES(?,?) ON CONFLICT(k) DO UPDATE SET v=excluded.v", (k, str(v)))

    def geti(self, k, default=0):
        v = self.get(k)
        try:
            return int(v) if v is not None else default
        except ValueError:
            return default

    # ---- roots ------------------------------------------------------------------------------------------
    def root(self, root):
        with self.lock:
            r = self.db.execute("SELECT root,author,created,state,reason,tries,next_try,added,updated,asked "
                                "FROM roots WHERE root=?", (root,)).fetchone()
        if r is None:
            return None
        return dict(zip(("root", "author", "created", "state", "reason", "tries", "next_try", "added",
                         "updated", "asked"), r))

    def add_root(self, root):
        t = now_ms()
        with self.lock:
            self.db.execute("INSERT OR IGNORE INTO roots(root,state,added,updated,asked) VALUES(?,?,?,?,?)",
                            (root, "pending", t, t, t))

    def touch(self, root):
        with self.lock:
            self.db.execute("UPDATE roots SET asked=? WHERE root=?", (now_ms(), root))

    def set_root(self, root, **kw):
        kw["updated"] = now_ms()
        cols = ",".join("%s=?" % k for k in kw)
        with self.lock:
            self.db.execute("UPDATE roots SET %s WHERE root=?" % cols, tuple(kw.values()) + (root,))

    def drop_root(self, root):
        with self.lock:
            self.db.execute("DELETE FROM roots WHERE root=? AND state='invalid'", (root,))

    def roots_in(self, state, due_by=None):
        q = "SELECT root FROM roots WHERE state=?"
        a = [state]
        if due_by is not None:
            q += " AND next_try<=?"
            a.append(due_by)
        with self.lock:
            return [r[0] for r in self.db.execute(q + " ORDER BY root", a)]

    def ready_roots(self):
        with self.lock:
            return [(r[0], r[1]) for r in
                    self.db.execute("SELECT root,author FROM roots WHERE state='ready' ORDER BY root")]

    def count_roots(self, live_only=True):
        q = "SELECT count(*) FROM roots" + (" WHERE state!='invalid'" if live_only else "")
        with self.lock:
            return self.db.execute(q).fetchone()[0]

    def expire_invalid(self, older_than):
        with self.lock:
            self.db.execute("DELETE FROM roots WHERE state='invalid' AND updated<?", (older_than,))

    # ---- posts ------------------------------------------------------------------------------------------
    def add_posts(self, rows):
        """rows: iterable of (id, root, parent, event). Returns how many were new."""
        new = 0
        t = now_ms()
        with self.lock:
            self.db.execute("BEGIN IMMEDIATE")
            try:
                head = self.db.execute("SELECT coalesce(max(seq),0) FROM posts").fetchone()[0]
                for pid, root, parent, event in rows:
                    if self.db.execute("SELECT 1 FROM posts WHERE id=?", (pid,)).fetchone():
                        continue
                    head += 1
                    self.db.execute("INSERT INTO posts(id,root,parent,event,seq,seen) VALUES(?,?,?,?,?,?)",
                                    (pid, root, parent, 1 if event else 0, head, t))
                    new += 1
                self.db.execute("COMMIT")
            except Exception:
                self.db.execute("ROLLBACK")
                raise
        return new

    def thread(self, root):
        with self.lock:
            return self.db.execute("SELECT id,parent,event,seq FROM posts WHERE root=? ORDER BY id",
                                   (root,)).fetchall()

    def head(self):
        with self.lock:
            return self.db.execute("SELECT coalesce(max(seq),0) FROM posts").fetchone()[0]

    def changes(self, since, limit, roots=None):
        q = "SELECT seq,root,id,parent,event FROM posts WHERE seq>?"
        a = [since]
        if roots:
            q += " AND root IN (%s)" % ",".join("?" * len(roots))
            a += list(roots)
        q += " ORDER BY seq LIMIT ?"
        a.append(limit + 1)
        with self.lock:
            rows = self.db.execute(q, a).fetchall()
        return rows[:limit], len(rows) > limit
