/*  %x operator page.
 *
 *  Every string that came from X or from another ship is hostile.  It reaches
 *  the page only through textContent (el() below); this file never parses
 *  a string as markup.  Post ids and
 *  author ids are strings and are never turned into numbers; a link to
 *  x.com is built only from a string that is 1..19 decimal digits, or from
 *  a screen name that is 1..15 characters of [A-Za-z0-9_].
 *  A field the agent did not send is shown as a dash.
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
  var nymOf = {};         // @p -> mnemonym, for the lists that carry only a ship
  var DASH = '\u2014';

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
  // control characters and bidi overrides are dropped: a name must not reorder the text around it
  var CTRL = /[\u0000-\u001f\u007f-\u009f\u200e\u200f\u202a-\u202e\u2066-\u2069]/g;
  function cut(s, n) { s = str(s).replace(CTRL, ''); return s.length > n ? s.slice(0, n) + '…' : s; }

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
  function isHandle(v) { return typeof v === 'string' && /^[A-Za-z0-9_]{1,15}$/.test(v); }
  // "@handle", a link to the profile only when the handle is a well-formed screen name
  function handleNode(handle) {
    handle = str(handle);
    if (!handle) return el('span', 'xname dim', DASH);
    if (!isHandle(handle)) return el('span', 'xname', '@' + cut(handle, 64));
    var a = el('a', 'xname', '@' + handle);
    a.href = 'https://x.com/' + handle;
    a.target = '_blank';
    a.rel = 'noopener noreferrer';
    a.referrerPolicy = 'no-referrer';
    a.title = 'Open @' + handle + ' on x.com';
    return a;
  }
  // the descriptive X fields of an identity; the flat fields first, the older nested "x" object second
  function xOf(i) {
    var x = obj(i.x);
    return {
      handle: str(i.handle) || str(x.handle),
      name: str(i.name) || str(x.name),
      author: i.author !== undefined && i.author !== null ? i.author : x.id
    };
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
    'gone': 'the post is gone',
    'unreachable': 'X could not be reached', 'busy': 'fetch budget used up; try again shortly',
    'halted': 'fetching is paused (X endpoint changed or blocked)', 'edited': 'a post in the thread was edited',
    'regress': 'older than the key already known', 'conflict': 'a competing key post that is later than the one already known; the earlier one wins',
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
    act('add', 'add', { tip: id }, msg).then(function (ok) {
      if (ok) {
        $('add-in').value = '';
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

  function dash(v) { return v === null || v === undefined || v === '' ? DASH : cut(String(v), 24); }

  // the mnemonym, click to copy; falls back to the @p when the ship has no mnemonym
  function nymNode(nym, ship) {
    nym = str(nym); ship = str(ship);
    if (!nym) return el('span', 'mono', ship ? cut(ship, 140) : DASH);
    var b = el('button', 'nym copy'), shown = cut(nym, 200).split('.');
    shown.forEach(function (w, n) {            // may break before each dot
      if (n > 0) add(b, el('wbr'), '.');
      if (w) add(b, w);
    });
    b.type = 'button';
    b.title = 'Click to copy';
    b.addEventListener('click', function () {
      var done = function (ok) {
        b.title = ok ? 'Copied' : 'Could not copy; select the text instead';
        b.className = ok ? 'nym copy copied' : 'nym copy';
        setTimeout(function () { b.title = 'Click to copy'; b.className = 'nym copy'; }, 1500);
      };
      try {
        var cb = typeof navigator !== 'undefined' && navigator.clipboard;
        if (cb && cb.writeText) cb.writeText(nym).then(function () { done(true); }, function () { done(false); });
        else done(false);
      } catch (e) { done(false); }
    });
    return b;
  }
  function shipNode(ship) { return el('div', 'note dim mono', cut(str(ship), 140)); }
  // a ship in a list that carries no mnemonym: the mnemonym when this page knows it, else the @p
  function shipLabel(ship) {
    ship = str(ship);
    var nym = Object.prototype.hasOwnProperty.call(nymOf, ship) ? nymOf[ship] : '';
    var s = el('span', 'mainname');
    if (nym) { add(s, el('span', 'nym', cut(nym, 200))); if (showP) add(s, shipNode(ship)); }
    else add(s, el('span', 'mono', cut(ship, 140)));
    return s;
  }
  function created(v) {
    v = str(v);
    return v ? el('span', 'xname', cut(v, 48)) : el('span', 'dim', DASH);
  }

  function drawOwn(s) {
    var o = obj(s.own), box = $('own'), now = num(s.now) || 0;
    var ship = str(o.ship) || str(s.our);
    clear(box);
    kv(box, 'Groundwire ID', nymNode(o.nym, ship));
    if (showP && str(o.nym)) kv(box, '@p', el('span', 'mono', ship ? cut(ship, 140) : DASH));
    if (o.x !== true || o.state === 'none') {
      kv(box, 'X identity', el('span', 'dim', 'none: this ship\'s key is not an %x key'));
      return;
    }
    var x = xOf(o);
    var acct = el('span');
    add(acct, handleNode(x.handle));
    if (x.name) add(acct, ' ', el('span', 'xname dim', cut(x.name, 256)));
    kv(box, 'X account', acct);
    kv(box, 'X user id', isId(x.author) ? userLink(x.author, x.author) : el('span', 'id dim', dash(x.author)));

    var state = str(o.state);
    var bd = state === 'verified' ? badge('verified', 'ok')
           : state === 'pending' ? badge('checking', '')
           : state === 'failed' ? badge('failed', 'err')
           : badge(cut(state, 24) || 'unknown', '');
    var v = el('span');
    add(v, bd);
    if (o.why) add(v, ' ', el('span', 'note err', why(o.why)));
    kv(box, 'Own thread', v);

    var root = el('span');
    add(root, o.root === null || o.root === undefined ? el('span', 'dim', DASH) : postLink(o.root));
    if (str(o.created)) add(root, ' ', el('span', 'note dim', 'posted '), created(o.created));
    kv(box, 'Root post', root);
    var tip = el('span');
    add(tip, o.tip === null || o.tip === undefined ? el('span', 'dim', DASH) : postLink(o.tip));
    var r = num(o.replies);
    if (r !== null) add(tip, ' ', el('span', 'small dim', r + (r === 1 ? ' reply on X' : ' replies on X')));
    kv(box, 'Newest key post', tip);
    kv(box, 'Key events', dash(o.events));
    kv(box, 'Thread life / rift', dash(o.life) + ' / ' + dash(o.rift));
    var j = el('span', null, dash(o.jael_life) + ' / ' + dash(o.jael_rift));
    if (o.match === false) add(j, ' ', badge('mismatch', 'err'));
    else if (o.match === true) add(j, ' ', badge('match', 'ok'));
    kv(box, 'Jael life / rift', j);
    kv(box, 'Published address', str(o.fief) ? el('span', 'mono', cut(o.fief, 64))
      : el('span', 'dim', 'none (cannot be reached first)'));
    kv(box, 'Last checked', num(o.checked) !== null && o.checked > 0 ? when(o.checked, now) : el('span', 'dim', DASH));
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
    if (num(i.strikes) !== null && i.strikes > 0) add(c, el('div', 'note warn', 'failed checks: ' + i.strikes + ' of 3'));
    if (i.why) add(c, el('div', 'note err', 'last check: ' + why(i.why)));
    if (i.rival !== null && i.rival !== undefined) {
      add(c, add(el('div', 'note dim', 'ignored a later competing key post: '), postLink(i.rival)));
    }
    return c;
  }

  function identRow(i, now) {
    var ship = str(i.ship), ok = isShip(ship);
    var tr = el('tr', i.status === 'verified' ? '' : 'off');
    function td(label, cls) { var d = el('td', cls); d.setAttribute('data-label', label); add(tr, d); return d; }

    var name = el('div');
    add(name, nymNode(i.nym, ship));
    if (showP && str(i.nym)) add(name, shipNode(ship));
    add(td('Groundwire ID', 'name'), name);

    var x = xOf(i), xc = el('div');
    add(xc, add(el('div'), handleNode(x.handle)));
    if (x.name) add(xc, el('div', 'xname dim', cut(x.name, 256)));
    add(xc, add(el('div', 'note dim', 'id '), isId(x.author) ? userLink(x.author, x.author) : el('span', 'id dim', dash(x.author))));
    add(td('X account', 'xacct'), xc);

    var posts = el('div');
    add(posts, add(el('div', null, 'root '), postLink(i.root)));
    add(posts, add(el('div', null, 'newest '), postLink(i.tip)));
    var ch = num(i.events) !== null ? i.events : arr(i.chain).length;
    if (ch) add(posts, el('div', 'note dim', ch + (ch === 1 ? ' key event' : ' key events')));
    if (str(i.created)) add(posts, add(el('div', 'note dim', 'root posted '), created(i.created)));
    var rp = num(i.replies);
    if (rp !== null && rp > 0) add(posts, el('div', 'small dim', rp + (rp === 1 ? ' reply on X' : ' replies on X')));
    add(td('Posts'), posts);

    add(td('Status'), statusCell(i, now));

    add(td('Life / rift'), el('div', null, dash(i.life) + ' / ' + dash(i.rift)));
    add(td('Address'), str(i.fief) ? el('div', 'mono', cut(i.fief, 64)) : el('div', 'dim', 'none'));

    var chk = el('div');
    add(chk, num(i.checked) !== null && i.checked > 0 ? when(i.checked, now) : el('span', 'dim', DASH));
    if (num(i.due) !== null) add(chk, add(el('div', 'note dim', 'next '), when(i.due, now)));
    add(td('Last checked'), chk);

    var src = str(i.source);
    var prov = el('div');
    add(prov, el('div', null, src === 'packet' ? 'signed attestation' : src === 'manual' ? 'operator (by post link)'
      : src === 'own' ? 'own thread' : cut(src, 24) || DASH));
    if (num(i.first) !== null) add(prov, add(el('div', 'note dim', 'first seen '), when(i.first, now)));
    add(td('Learned from'), prov);

    var acts = el('div', 'acts');
    if (ok) {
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
    ['Groundwire ID', 'X account', 'Posts', 'Status', 'Life / rift', 'Address', 'Last checked', 'Learned from', 'Actions'].forEach(function (x) {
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
      if (state === 'verified') add(m, badge('added', 'ok'), ' ', shipLabel(a.ship));
      else if (state === 'failed') add(m, badge('failed', 'err'), ' ', el('span', 'note err', why(a.why)));
      else add(m, badge('checking', ''));
      add(li, m, add(el('span', 'dim'), when(a.at, now)));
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
      add(m, shipLabel(c.ship));
      add(m, el('div', 'note err', why(c.why)));
      var d = el('div', 'note dim', 'tip ');
      add(d, postLink(c.tip), ' · tries ' + show(c.tries) + ' · retry ');
      add(d, when(c.until, now));
      add(m, d);
      add(li, m);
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
      add(li, add(el('span', 'main'), shipLabel(w)));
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
    // The fetch budget is shown only when the agent reports it: {"tokens": n, "cap": n} or a bare
    // number, under "bucket" or "tokens".
    var bk = s.bucket !== undefined ? s.bucket : s.tokens, tk = null;
    if (num(bk) !== null) tk = String(bk);
    else if (bk && typeof bk === 'object' && num(bk.tokens) !== null) tk = bk.tokens + (num(bk.cap) !== null ? ' of ' + bk.cap : '');
    if (tk !== null) kv(box, 'Fetch tokens', tk);
    if (num(s.bad) !== null) kv(box, 'Failed canary checks', s.bad + ' of 5');
    kv(box, 'Jobs', show(busy.jobs) + ' running, ' + show(busy.queued) + ' queued');
    kv(box, 'Endpoint', s.test === true ? el('span', 'note warn', 'test: ' + cut(s.base, 128)) : 'X (real)');
    var r = num(s.refresh);
    kv(box, 'Recheck interval', r === null ? 'unknown' : (r % 3600 === 0 ? (r / 3600) + ' h' : r + ' s'));
    kv(box, 'Ship time', stamp(s.now) || 'unknown');
  }

  function drawSettings(s) {
    var inp = $('set-refresh');
    if (!setDirty && document.activeElement !== inp) {
      var r = num(s.refresh);
      inp.value = r === null ? '' : String(Math.round(r / 3600));
    }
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
    nymOf = {};
    var own = obj(st.own);
    if (isShip(own.ship) && str(own.nym)) nymOf[own.ship] = own.nym;
    arr(st.ids).forEach(function (i) { i = obj(i); if (isShip(i.ship) && str(i.nym)) nymOf[i.ship] = i.nym; });
    drawBanners(st);
    drawOwn(st);
    drawAdds(st, now);
    drawIds(st, now);
    drawCold(st, now);
    drawBlock(st);
    drawHealth(st, now);
    drawSettings(st);
    $('add-go').disabled = !!pending.add;
    var foot = $('foot'), our = str(own.ship) || str(st.our);
    clear(foot);
    if (str(own.nym)) {
      add(foot, el('span', 'nym', cut(own.nym, 200)));
      if (showP) add(foot, ' ', el('span', 'mono', cut(our, 140)));
    } else add(foot, el('span', 'mono', our ? cut(our, 140) : DASH));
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
    document.addEventListener('visibilitychange', function () { if (!document.hidden) schedule(0); });
    tick();
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init);
  else init();
})();
