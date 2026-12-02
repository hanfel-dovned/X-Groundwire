/*  %x operator page.
 *
 *  Every string that came from X or from another ship is hostile.  It reaches
 *  the page only through textContent (el() below); this file never parses
 *  a string as markup.  Post ids and
 *  author ids are strings and are never turned into numbers; a link to
 *  x.com is built only from a string that is 1..19 decimal digits.
 */
(function () {
  'use strict';

  var API = '/apps/x/api/';
  var LOGIN = '/~/login?redirect=/apps/x';
  var POLL_IDLE = 5000, POLL_BUSY = 2000, POLL_FAIL = 10000;
  var MAX_ID = BigInt('9223372036854775807');
  var URL_RE = /^(?:https?:\/\/)?(?:www\.|mobile\.)?(?:x|twitter)\.com\/(?:[A-Za-z0-9_]{1,15}|i(?:\/web)?)\/status(?:es)?\/([0-9]{1,19})(?:[\/?#].*)?$/;

  var st = null;          // last state object
  var csrf = '';
  var lastKey = '';       // serialised state without .now
  var lastDraw = 0;
  var timer = null;
  var inflight = false;
  var pending = {};       // action key -> true while a POST is out
  var showP = false;
  var setDirty = false;

  try { showP = window.localStorage.getItem('x-show-p') === '1'; } catch (e) { /* no storage */ }

  // ---------------------------------------------------------------- dom
  function $(id) { return document.getElementById(id); }

  function el(tag, cls, text) {
    var n = document.createElement(tag);
    if (cls) n.className = cls;
    if (text !== undefined && text !== null) n.textContent = String(text);
    return n;
  }
  function add(parent) {
    for (var i = 1; i < arguments.length; i++) {
      var c = arguments[i];
      if (c === null || c === undefined) continue;
      parent.appendChild(typeof c === 'string' ? document.createTextNode(c) : c);
    }
    return parent;
  }
  function clear(n) { while (n.firstChild) n.removeChild(n.firstChild); }

  // ---------------------------------------------------------------- data guards
  function str(v) { return typeof v === 'string' ? v : ''; }
  function num(v) { return typeof v === 'number' && isFinite(v) ? v : null; }
  function arr(v) { return Array.isArray(v) ? v : []; }
  function obj(v) { return v && typeof v === 'object' && !Array.isArray(v) ? v : {}; }
  function isId(v) { return typeof v === 'string' && /^[1-9][0-9]{0,18}$/.test(v); }
  function isShip(v) { return typeof v === 'string' && /^~[a-z-]{3,120}$/.test(v); }
  function cut(s, n) { s = str(s); return s.length > n ? s.slice(0, n) + '…' : s; }

  function postLink(id, label) {
    if (!isId(id)) return el('span', 'id dim', id === null || id === undefined ? 'none' : cut(String(id), 24));
    var a = el('a', 'id', label || id);
    a.href = 'https://x.com/i/status/' + id;
    a.target = '_blank';
    a.rel = 'noopener noreferrer';
    a.referrerPolicy = 'no-referrer';
    a.title = 'Open post ' + id + ' on x.com';
    return a;
  }
  function userLink(id, label) {
    if (!isId(id)) return el('span', 'id dim', label);
    var a = el('a', 'id', label);
    a.href = 'https://x.com/i/user/' + id;
    a.target = '_blank';
    a.rel = 'noopener noreferrer';
    a.referrerPolicy = 'no-referrer';
    return a;
  }

  // ---------------------------------------------------------------- time
  function ago(t, now) {
    t = num(t);
    if (t === null || t <= 0) return 'never';
    var d = now - t, f = d < 0;
    d = Math.abs(d);
    var s = d < 60 ? Math.round(d) + ' s'
          : d < 3600 ? Math.round(d / 60) + ' min'
          : d < 172800 ? Math.round(d / 3600) + ' h'
          : Math.round(d / 86400) + ' d';
    return f ? 'in ' + s : s + ' ago';
  }
  function stamp(t) {
    t = num(t);
    if (t === null || t <= 0) return '';
    try { return new Date(t * 1000).toLocaleString(); } catch (e) { return ''; }
  }
  function when(t, now) {
    var s = el('span', null, ago(t, now));
    var full = stamp(t);
    if (full) s.title = full;
    return s;
  }

  // ---------------------------------------------------------------- words
  var WHY = {
    'auth': 'not logged in', 'csrf': 'the page token expired; try again', 'content-type': 'bad request type',
    'too-large': 'request too large', 'bad-json': 'the ship could not read the request',
    'bad-id': 'not a valid post id', 'bad-ship': 'not a valid ship name',
    'unsettled': 'the tip has replies (strict is on)', 'gone': 'the post is gone',
    'unreachable': 'X could not be reached', 'busy': 'fetch budget used up; try again shortly',
    'halted': 'fetching is paused (X endpoint changed or blocked)', 'edited': 'a post in the thread was edited',
    'regress': 'older than the key already known', 'conflict': 'a different thread for the same key',
    'blocked': 'blocked', 'full': 'identity table full', 'author-full': 'too many comets for one X account',
    'unregistered': 'not registered with Jael', 'not-comet': 'not a comet', 'ours': 'that is this ship',
    'in-flight': 'already being checked', 'cold': 'refused recently', 'old': 'older than the key already known',
    'known': 'already known', 'queue-full': 'queue full; try again shortly',
    'author': 'a post is by a different X account', 'link': 'the posts do not form one thread',
    'root-text': 'the root post\'s text must be exactly the word groundwire', 'no-event': 'the post is not a key event',
    'nym': 'the name in the post does not match the comet'
  };
  function why(tag) {
    tag = str(tag);
    if (!tag) return '';
    return Object.prototype.hasOwnProperty.call(WHY, tag) ? WHY[tag] + ' (' + tag + ')' : cut(tag, 48);
  }

  // ---------------------------------------------------------------- network
  function setConn(text, bad) {
    var c = $('conn');
    c.textContent = text;
    c.className = bad ? 'conn bad' : 'conn';
  }

  function readJson(r) {
    return r.text().then(function (t) {
      try { return JSON.parse(t); } catch (e) { return null; }
    });
  }

  function load() {
    if (inflight) return Promise.resolve(false);
    inflight = true;
    return fetch(API + 'state', { credentials: 'same-origin', cache: 'no-store', headers: { 'accept': 'application/json' } })
      .then(function (r) {
        if (r.status === 401) { needLogin(); return false; }
        if (!r.ok) throw new Error('HTTP ' + r.status);
        return readJson(r).then(function (j) {
          if (!j || typeof j !== 'object' || Array.isArray(j)) throw new Error('bad answer');
          st = j;
          csrf = str(j.csrf);
          draw(false);
          setConn('live', false);
          return true;
        });
      })
      .catch(function (e) {
        setConn('cannot reach the ship (' + cut(String(e && e.message || e), 40) + ')', true);
        return false;
      })
      .then(function (ok) { inflight = false; return ok; });
  }

  function needLogin() {
    setConn('not logged in', true);
    var b = $('banners');
    clear(b);
    var p = el('p', 'banner err', 'You are not logged in to this ship. ');
    var a = el('a', null, 'Log in');
    a.href = LOGIN;
    add(b, add(p, a));
  }

  function schedule(ms) {
    if (timer) clearTimeout(timer);
    timer = setTimeout(tick, ms);
  }
  function tick() {
    timer = null;
    if (document.hidden) return;        // resumed by visibilitychange
    load().then(function (ok) {
      var busy = st && (obj(st.busy).jobs > 0 || obj(st.busy).queued > 0);
      schedule(!ok ? POLL_FAIL : busy ? POLL_BUSY : POLL_IDLE);
    });
  }

  // POST with the CSRF token (header x-csrf-token, the value of state.csrf).  One retry after a
  // 403 csrf, with a fresh token.  Resolves to {ok, err}.
  function send(path, body, again) {
    return fetch(API + path, {
      method: 'POST', credentials: 'same-origin', cache: 'no-store',
      headers: { 'content-type': 'application/json', 'x-csrf-token': csrf },
      body: JSON.stringify(body)
    }).then(function (r) {
      return readJson(r).then(function (j) {
        var err = j && typeof j.err === 'string' ? j.err : '';
        if (r.ok && j && j.ok === true) return { ok: true, err: '' };
        if (r.status === 401) { needLogin(); return { ok: false, err: 'auth' }; }
        if (r.status === 403 && err === 'csrf' && !again) {
          inflight = false;
          return load().then(function () { return send(path, body, true); });
        }
        return { ok: false, err: err || 'HTTP ' + r.status };
      });
    }).catch(function () { return { ok: false, err: 'cannot reach the ship' }; });
  }

  function act(key, path, body, msgNode) {
    if (pending[key]) return Promise.resolve(false);
    pending[key] = true;
    draw(true);
    return send(path, body).then(function (res) {
      delete pending[key];
      if (msgNode) {
        msgNode.className = res.ok ? 'msg ok' : 'msg err';
        msgNode.textContent = res.ok ? 'Sent.' : 'Refused: ' + why(res.err);
      } else if (!res.ok) {
        flash('Refused: ' + why(res.err));
      }
      inflight = false;
      return load().then(function () { draw(true); schedule(POLL_BUSY); return res.ok; });
    });
  }

  var flashNode = null, flashTimer = null;
  function flash(text) {
    flashNode = text;
    if (flashTimer) clearTimeout(flashTimer);
    flashTimer = setTimeout(function () { flashNode = null; draw(true); }, 8000);
    draw(true);
  }

  // ---------------------------------------------------------------- add form
  function parseTip(raw) {
    var s = str(raw).trim(), id = null;
    if (/^[0-9]{1,19}$/.test(s)) id = s;
    else { var m = URL_RE.exec(s); if (m) id = m[1]; }
    if (id === null) return null;
    if (!/^[1-9]/.test(id)) return null;
    try { if (BigInt(id) > MAX_ID) return null; } catch (e) { return null; }
    return id;
  }

  function doAdd() {
    var msg = $('add-msg');
    var id = parseTip($('add-in').value);
    if (id === null) {
      msg.className = 'msg err';
      msg.textContent = 'That is not a post link from x.com or twitter.com, or a post id.';
      return;
    }
    var accept = $('add-accept').checked === true;
    act('add', 'add', { tip: id, accept: accept }, msg).then(function (ok) {
      if (ok) {
        $('add-in').value = '';
        $('add-accept').checked = false;
        msg.textContent = 'Checking post ' + id + '. The result appears below.';
      }
    });
  }

  // ---------------------------------------------------------------- draw
  function button(text, cls, key, fn) {
    var b = el('button', cls, text);
    b.type = 'button';
    if (pending[key]) b.disabled = true;
    b.addEventListener('click', fn);
    return b;
  }

  function kv(parent, k, v) {
    add(parent, el('div', 'k', k));
    var d = el('div', 'v');
    add(d, v);
    add(parent, d);
  }

  function badge(text, kind) { return el('span', 'badge' + (kind ? ' ' + kind : ''), text); }

  function drawBanners(s) {
    var b = $('banners');
    clear(b);
    var own = obj(s.own);
    if (flashNode) add(b, el('p', 'banner err', flashNode));
    if (s.test === true) {
      add(b, el('p', 'banner warn', 'TEST MODE: posts are read from ' + cut(s.base, 128) +
        ', not from X. Nothing on this ship proves a real X account.'));
    }
    if (s.halt !== null && s.halt !== undefined) {
      add(b, el('p', 'banner err', 'X endpoint changed or blocked. Fetching is paused' +
        (num(s.halt) !== null ? ' until ' + stamp(s.halt) + ' (' + ago(s.halt, num(s.now) || 0) + ')' : '') +
        '. Nothing is verified or withdrawn meanwhile.'));
    }
    if (s.registered === false) {
      add(b, el('p', 'banner err', 'Not registered with Jael. This ship cannot yet accept or withdraw %x identities.'));
    }
    if (own.x === true && own.match === false) {
      add(b, el('p', 'banner err', 'This ship\'s thread on X does not match its keys in Jael (thread: life ' +
        show(own.life) + ', rift ' + show(own.rift) + '; Jael: life ' + show(own.jael_life) + ', rift ' +
        show(own.jael_rift) + '). Other ships will not accept it.'));
    }
  }
  function show(v) { return v === null || v === undefined ? 'unknown' : cut(String(v), 24); }

  function drawOwn(s) {
    var o = obj(s.own), box = $('own');
    clear(box);
    kv(box, 'Ship', el('span', 'mono', cut(str(o.ship) || str(s.our), 140)));
    if (o.x !== true || o.state === 'none') {
      kv(box, 'X identity', el('span', 'dim', 'none: this ship\'s key is not an %x key'));
      return;
    }
    var state = str(o.state);
    var bd = state === 'verified' ? badge('verified', 'ok')
           : state === 'pending' ? badge('checking', '')
           : state === 'failed' ? badge('failed', 'err')
           : badge(cut(state, 24), '');
    var v = el('span');
    add(v, bd);
    if (o.why) add(v, ' ', el('span', 'note err', why(o.why)));
    kv(box, 'Own thread', v);
    kv(box, 'Thread life / rift', show(o.life) + ' / ' + show(o.rift));
    var j = el('span', null, show(o.jael_life) + ' / ' + show(o.jael_rift));
    if (o.match === false) add(j, ' ', badge('mismatch', 'err'));
    else if (o.match === true) add(j, ' ', badge('match', 'ok'));
    kv(box, 'Jael life / rift', j);
    var r = num(o.replies);
    var rv = el('span', null, show(o.replies));
    if (r !== null && r > 0) add(rv, ' ', el('span', 'note warn', 'your tip has replies; strict verifiers will refuse it until you post a new key event or they accept it'));
    kv(box, 'Replies on tip', rv);
  }

  function statusCell(i, now) {
    var c = el('div');
    var status = str(i.status), lab, kind;
    if (status === 'verified') {
      if (i.attested === true) { lab = 'verified'; kind = 'ok'; }
      else if (i.source === 'manual') { lab = 'added by operator (X-only trust)'; kind = 'warn'; }
      else { lab = 'thread valid (not attested)'; kind = 'warn'; }
    } else if (status === 'stale') { lab = 'stale (withdrawn)'; kind = 'err'; }
    else if (status === 'forgot') { lab = 'forgotten'; kind = ''; }
    else { lab = cut(status, 24) || 'unknown'; kind = ''; }
    add(c, badge(lab, kind));
    if (i.checking === true) add(c, ' ', badge('checking', ''));
    if (i.accepted === true) add(c, el('div', 'note dim', 'tip accepted by operator'));
    if (i.loose === true) {
      add(c, el('div', 'note warn', 'loose: tip has replies; a newer key event may exist'));
    } else if (num(i.replies) !== null && i.replies > 0) {
      add(c, el('div', 'note dim', 'tip has replies (' + i.replies + ')'));
    }
    if (num(i.strikes) !== null && i.strikes > 0) add(c, el('div', 'note warn', 'failed checks: ' + i.strikes + ' of 3'));
    if (i.why) add(c, el('div', 'note err', 'last check: ' + why(i.why)));
    if (i.rival !== null && i.rival !== undefined) {
      add(c, add(el('div', 'note err', 'refused a competing tip: '), postLink(i.rival)));
    }
    return c;
  }

  function identRow(i, now) {
    var ship = str(i.ship), ok = isShip(ship);
    var tr = el('tr', i.status === 'verified' ? '' : 'off');
    function td(label, cls) { var d = el('td', cls); d.setAttribute('data-label', label); add(tr, d); return d; }

    var name = el('div');
    var nym = str(i.nym);
    if (showP || !nym) add(name, el('div', 'mono', cut(ship, 140)));
    else { var n = el('div', 'nym', cut(nym, 200)); n.title = cut(ship, 140); add(name, n); }
    add(td('Comet', 'name'), name);

    var x = obj(i.x), xc = el('div');
    var handle = str(x.handle);
    add(xc, el('div', 'xname', handle ? '@' + cut(handle, 64) : '(no handle)'));
    if (str(x.name)) add(xc, el('div', 'xname dim', cut(x.name, 256)));
    add(xc, add(el('div', 'note dim', 'account id '), userLink(x.id, isId(x.id) ? x.id : show(x.id))));
    add(td('X account', 'xacct'), xc);

    var posts = el('div');
    add(posts, add(el('div', null, 'root '), postLink(i.root)));
    add(posts, add(el('div', null, 'tip '), postLink(i.tip)));
    var ch = arr(i.chain).length;
    if (ch) add(posts, el('div', 'note dim', ch + (ch === 1 ? ' key event' : ' key events')));
    add(td('Posts'), posts);

    add(td('Status'), statusCell(i, now));

    var keys = el('div');
    add(keys, el('div', null, show(i.life) + ' / ' + show(i.rift)));
    add(keys, el('div', 'note dim mono', i.fief ? cut(str(i.fief), 40) : 'no fief'));
    add(td('Life / rift, fief'), keys);

    var chk = el('div');
    add(chk, when(i.checked, now));
    add(chk, add(el('div', 'note dim', 'next '), when(i.due, now)));
    add(td('Last checked'), chk);

    var src = str(i.source);
    var prov = el('div');
    add(prov, el('div', null, src === 'packet' ? 'signed attestation' : src === 'manual' ? 'operator (by post link)'
      : src === 'own' ? 'own thread' : cut(src, 24) || 'unknown'));
    add(prov, add(el('div', 'note dim', 'first seen '), when(i.first, now)));
    add(td('Provenance'), prov);

    var acts = el('div', 'acts');
    if (ok) {
      if (i.loose === true) add(acts, button('Accept', 'primary', 'accept ' + ship, function () {
        if (window.confirm('Accept this key even though its tip post has replies?\n\nOnly do this after reading the replies on X: a reply by the same account may carry a newer key.'))
          act('accept ' + ship, 'accept', { ship: ship });
      }));
      add(acts, button('Recheck', '', 'recheck ' + ship, function () { act('recheck ' + ship, 'recheck', { ship: ship }); }));
      if (i.status !== 'forgot') add(acts, button('Forget', 'danger', 'forget ' + ship, function () {
        if (window.confirm('Forget ' + ship + '?\n\nIts keys are withdrawn from this ship. The entry stays in the list so an older key cannot come back.'))
          act('forget ' + ship, 'forget', { ship: ship });
      }));
      add(acts, button('Block', 'danger', 'block ' + ship, function () {
        if (window.confirm('Block ' + ship + '?\n\nIt is forgotten and every later attestation from it is refused.'))
          act('block ' + ship, 'block', { ship: ship });
      }));
    }
    add(td('Actions'), acts);
    return tr;
  }

  function drawIds(s, now) {
    var box = $('ids'), ids = arr(s.ids);
    clear(box);
    $('ids-n').textContent = ids.length ? '(' + ids.length + ')' : '';
    if (!ids.length) { add(box, el('p', 'empty', 'No identities yet. Add one by post link, or wait for another %x comet to reach this ship.')); return; }
    var wrap = el('div', 'tablewrap'), t = el('table'), h = el('thead'), hr = el('tr'), b = el('tbody');
    ['Comet', 'X account', 'Posts', 'Status', 'Life / rift, fief', 'Last checked', 'Provenance', 'Actions'].forEach(function (x) {
      var th = el('th', null, x); th.scope = 'col'; add(hr, th);
    });
    ids.forEach(function (i) { add(b, identRow(obj(i), now)); });
    add(box, add(wrap, add(t, add(h, hr), b)));
  }

  function drawAdds(s, now) {
    var box = $('adds'), adds = arr(s.adds);
    clear(box);
    if (!adds.length) return;
    var ul = el('ul', 'list');
    adds.slice(0, 32).forEach(function (a) {
      a = obj(a);
      var li = el('li'), m = el('span', 'main'), state = str(a.state);
      add(m, postLink(a.tip), ' ');
      if (state === 'verified') add(m, badge('added', 'ok'), ' ', el('span', 'mono', cut(str(a.ship), 140)));
      else if (state === 'failed') add(m, badge('failed', 'err'), ' ', el('span', 'note err', why(a.why)));
      else add(m, badge('checking', ''));
      add(li, m, add(el('span', 'dim'), when(a.at, now)));
      if (state === 'failed' && a.why === 'unsettled' && isId(a.tip)) {
        add(li, button('Accept anyway', '', 'add ' + a.tip, function () {
          if (window.confirm('Add this post even though it has replies?\n\nOnly do this after reading the replies on X.'))
            act('add ' + a.tip, 'add', { tip: a.tip, accept: true });
        }));
      }
      add(ul, li);
    });
    add(box, ul);
  }

  function drawCold(s, now) {
    var box = $('cold'), cold = arr(s.cold);
    clear(box);
    $('cold-n').textContent = cold.length ? '(' + cold.length + ')' : '';
    if (!cold.length) { add(box, el('p', 'empty', 'None.')); return; }
    var ul = el('ul', 'list');
    cold.forEach(function (c) {
      c = obj(c);
      var li = el('li'), m = el('span', 'main');
      add(m, el('span', 'mono', cut(str(c.ship), 140)));
      add(m, el('div', 'note err', why(c.why)));
      var d = el('div', 'note dim', 'tip ');
      add(d, postLink(c.tip), ' · tries ' + show(c.tries) + ' · retry ');
      add(d, when(c.until, now));
      add(m, d);
      add(li, m);
      if (c.why === 'unsettled' && isId(c.tip)) {
        add(li, button('Accept anyway', '', 'add ' + c.tip, function () {
          if (window.confirm('Add this comet from its post even though the post has replies?\n\nOnly do this after reading the replies on X. The result is an operator-added identity (X-only trust).'))
            act('add ' + c.tip, 'add', { tip: c.tip, accept: true });
        }));
      }
      add(ul, li);
    });
    add(box, ul);
  }

  function drawBlock(s) {
    var box = $('block'), bl = arr(s.block);
    clear(box);
    $('block-n').textContent = bl.length ? '(' + bl.length + ')' : '';
    if (!bl.length) { add(box, el('p', 'empty', 'None.')); return; }
    var ul = el('ul', 'list');
    bl.forEach(function (w) {
      w = str(w);
      var li = el('li');
      add(li, el('span', 'main mono', cut(w, 140)));
      if (isShip(w)) add(li, button('Unblock', '', 'unblock ' + w, function () { act('unblock ' + w, 'unblock', { ship: w }); }));
      add(ul, li);
    });
    add(box, ul);
  }

  function drawHealth(s, now) {
    var box = $('health'), busy = obj(s.busy);
    clear(box);
    kv(box, 'Jael registration', s.registered === true ? badge('registered', 'ok') : badge('not registered with Jael', 'err'));
    var br;
    if (s.halt === null || s.halt === undefined) br = badge('closed (fetching)', 'ok');
    else { br = el('span'); add(br, badge('open (paused)', 'err'), ' until ', when(s.halt, now)); }
    kv(box, 'Circuit breaker', br);
    // The contract's state object (4.6) has no token-bucket field.  Shown when the agent sends one:
    // either {"tokens": n, "cap": n} or a bare number under "bucket".
    var bk = s.bucket, tk = null;
    if (num(bk) !== null) tk = String(bk);
    else if (bk && typeof bk === 'object' && num(bk.tokens) !== null) tk = bk.tokens + (num(bk.cap) !== null ? ' of ' + bk.cap : ' of 60');
    kv(box, 'Fetch tokens', tk === null ? el('span', 'dim', 'not reported by this agent') : tk);
    if (num(s.bad) !== null) kv(box, 'Failed canary checks', s.bad + ' of 5');
    kv(box, 'Jobs', show(busy.jobs) + ' running, ' + show(busy.queued) + ' queued');
    kv(box, 'Endpoint', s.test === true ? el('span', 'note warn', 'test: ' + cut(s.base, 128)) : 'X (real)');
    var r = num(s.refresh);
    kv(box, 'Recheck interval', r === null ? 'unknown' : (r % 3600 === 0 ? (r / 3600) + ' h' : r + ' s'));
    kv(box, 'Strict', s.strict === true ? 'on' : 'off');
    kv(box, 'Ship time', stamp(s.now) || 'unknown');
  }

  function drawSettings(s) {
    var inp = $('set-refresh'), chk = $('set-strict');
    if (!setDirty && document.activeElement !== inp) {
      var r = num(s.refresh);
      inp.value = r === null ? '' : String(Math.round(r / 3600));
    }
    if (!pending.strict) chk.checked = s.strict === true;
    chk.disabled = !!pending.strict;
    $('set-refresh-go').disabled = !!pending.refresh;
  }

  function draw(force) {
    if (!st) return;
    var copy = {};
    for (var k in st) if (Object.prototype.hasOwnProperty.call(st, k) && k !== 'now' && k !== 'csrf') copy[k] = st[k];
    var key = JSON.stringify(copy), t = Date.now();
    if (!force && key === lastKey && t - lastDraw < 30000) return;
    lastKey = key; lastDraw = t;
    var now = num(st.now) || Math.floor(t / 1000);
    drawBanners(st);
    drawOwn(st);
    drawAdds(st, now);
    drawIds(st, now);
    drawCold(st, now);
    drawBlock(st);
    drawHealth(st, now);
    drawSettings(st);
    $('add-go').disabled = !!pending.add;
    $('foot').textContent = cut(str(st.our), 140);
  }

  // ---------------------------------------------------------------- wire up
  function init() {
    $('show-p').checked = showP;
    $('show-p').addEventListener('change', function () {
      showP = $('show-p').checked === true;
      try { window.localStorage.setItem('x-show-p', showP ? '1' : '0'); } catch (e) { /* no storage */ }
      draw(true);
    });
    $('add-go').addEventListener('click', doAdd);
    $('add-in').addEventListener('keydown', function (e) { if (e.key === 'Enter') { e.preventDefault(); doAdd(); } });
    $('set-refresh').addEventListener('input', function () { setDirty = true; });
    $('set-refresh-go').addEventListener('click', function () {
      var msg = $('set-msg'), h = Number($('set-refresh').value);
      if (!(Number.isInteger(h) && h >= 1 && h <= 168)) {
        msg.className = 'msg err';
        msg.textContent = 'Enter a whole number of hours from 1 to 168.';
        return;
      }
      act('refresh', 'config', { refresh: h * 3600 }, msg).then(function () { setDirty = false; draw(true); });
    });
    $('set-strict').addEventListener('change', function () {
      act('strict', 'config', { strict: $('set-strict').checked === true }, $('set-msg'));
    });
    document.addEventListener('visibilitychange', function () { if (!document.hidden) schedule(0); });
    tick();
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init);
  else init();
})();
