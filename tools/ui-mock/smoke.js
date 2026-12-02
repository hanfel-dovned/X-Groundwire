#!/usr/bin/env node
// Smoke test for desk/app/x/app.js without a browser: a minimal fake DOM, a fake fetch that
// answers from the sample files, and assertions on what the page built.  It checks that the
// script runs on every sample, that hostile strings end up only as text, that every link goes
// to x.com by a numeric id with rel=noopener, and that POSTs carry the CSRF header.
// This is not a browser: layout, CSS and the real CSP are not exercised.
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const HERE = __dirname, APP = path.join(HERE, '..', '..', 'desk', 'app', 'x');
const src = fs.readFileSync(path.join(APP, 'app.js'), 'utf8');
const html = fs.readFileSync(path.join(APP, 'index.html'), 'utf8');
let failed = 0;
function ok(cond, what) { if (!cond) { failed++; console.log('FAIL ' + what); } }

function Node(tag) {
  this.tag = tag; this.children = []; this.attrs = {}; this.listeners = {}; this.className = '';
  this._text = null; this.value = ''; this.checked = false; this.disabled = false;
}
Node.prototype = {
  appendChild(c) { this.children.push(c); c.parent = this; return c; },
  removeChild(c) { this.children.splice(this.children.indexOf(c), 1); return c; },
  get firstChild() { return this.children[0] || null; },
  setAttribute(k, v) { this.attrs[k] = String(v); },
  addEventListener(t, f) { (this.listeners[t] = this.listeners[t] || []).push(f); },
  fire(t, e) { (this.listeners[t] || []).forEach(f => f(e || { preventDefault() {} })); },
  set textContent(v) { this.children = []; this._text = String(v); },
  get textContent() { return (this._text || '') + this.children.map(c => c.textContent).join(''); },
  set innerHTML(v) { throw new Error('innerHTML used'); },
  walk(f) { f(this); this.children.forEach(c => c.walk && c.walk(f)); },
};
function Text(t) { this.textContent = t; this.tag = '#text'; }
Text.prototype.walk = function (f) { f(this); };

function run(state, opts) {
  opts = opts || {};
  const byId = {}, posts = [], confirms = [];
  for (const m of html.matchAll(/<(\w+)[^>]*\bid="([^"]+)"/g)) byId[m[2]] = new Node(m[1]);
  const document = {
    hidden: false, readyState: 'complete', activeElement: null,
    getElementById: id => { if (!byId[id]) throw new Error('no element #' + id); return byId[id]; },
    createElement: t => new Node(t), createTextNode: t => new Text(t), addEventListener() {},
  };
  let csrf = state.csrf;
  const fetch = (url, o) => {
    o = o || {};
    const res = (status, body) => Promise.resolve({ status, ok: status >= 200 && status < 300, text: () => Promise.resolve(JSON.stringify(body)) });
    if (opts.guest) return res(401, { ok: false, err: 'auth' });
    if ((o.method || 'GET') === 'GET') return res(200, Object.assign({}, state, { csrf }));
    posts.push({ url, headers: o.headers, body: o.body });
    if (o.headers['x-csrf-token'] !== csrf) return res(403, { ok: false, err: 'csrf' });
    return res(url.endsWith('/add') ? 202 : 200, { ok: true });
  };
  const timers = [];
  const ctx = {
    document, fetch, BigInt, JSON, Math, Date, Number, Object, String, Array, Promise, Error, RegExp,
    setTimeout: (f, ms) => { timers.push(f); return timers.length; }, clearTimeout() {},
    window: { localStorage: { getItem: () => null, setItem() {} }, confirm: m => { confirms.push(m); return true; } },
  };
  vm.runInNewContext(src, ctx, { filename: 'app.js' });
  const settle = () => new Promise(r => setImmediate(() => setImmediate(() => setImmediate(r))));
  return settle().then(() => ({ byId, posts, confirms, settle, rotate: () => { csrf = 'rotated'; } }));
}

function all(byId) { const out = []; Object.values(byId).forEach(n => n.walk(x => out.push(x))); return out; }
function text(byId) { return Object.values(byId).map(n => n.textContent).join('\n'); }
function checkLinks(byId, name) {
  const as = all(byId).filter(n => n.tag === 'a');
  as.forEach(a => {
    if (a.href === '/~/login?redirect=/apps/x') return;
    ok(/^https:\/\/x\.com\/i\/(status|user)\/[1-9][0-9]{0,18}$/.test(a.href), name + ': link href ' + a.href);
    ok(a.rel === 'noopener noreferrer' && a.target === '_blank', name + ': link rel/target');
  });
  const bad = all(byId).filter(n => !['#text', 'a', 'span', 'div', 'p', 'button', 'table', 'thead', 'tbody', 'tr', 'th', 'td', 'ul', 'li',
    'input', 'section', 'h2', 'main', 'header', 'footer', 'label', 'h1'].includes(n.tag));
  ok(bad.length === 0, name + ': unexpected elements ' + bad.map(n => n.tag).join(','));
  return as;
}
const load = n => JSON.parse(fs.readFileSync(path.join(HERE, n), 'utf8'));
function buttons(byId, label) { return all(byId).filter(n => n.tag === 'button' && n.textContent === label); }

(async function () {
  // --- `node smoke.js --live FILE`: a state object captured from a RUNNING agent
  //     (tools/httpcheck.py --dump-state FILE).  checks that lib/x-json's real output renders
  const li = process.argv.indexOf('--live');
  if (li > 0) {
    const s = JSON.parse(fs.readFileSync(process.argv[li + 1], 'utf8'));
    const r = await run(s), t = text(r.byId);
    ok(r.byId.conn.textContent === 'live', 'live: conn live, got ' + r.byId.conn.textContent);
    checkLinks(r.byId, 'live');
    (s.ids || []).forEach(i => {
      ok(t.includes(i.nym), 'live: nym of ' + i.ship + ' shown');
      if (i.x && i.x.handle) ok(t.includes('@' + i.x.handle), 'live: handle of ' + i.ship);
      if (i.fief) ok(t.includes(i.fief), 'live: fief of ' + i.ship);
    });
    ok(!t.includes('undefined') && !t.includes('NaN') && !t.includes('[object'), 'live: no undefined/NaN/[object in the page text');
    if (s.test) ok(/test mode/i.test(t), 'live: test-mode banner');
    if (s.registered === false) ok(/not registered with Jael/i.test(t), 'live: unregistered banner');
    console.log(failed ? failed + ' FAILED (live)' : 'LIVE OK: ' + (s.ids || []).length + ' peers, ' +
      (s.adds || []).length + ' add-log entries, ' + (s.cold || []).length + ' cold entries rendered');
    process.exit(failed ? 1 : 0);
  }
  // --- normal sample
  let s = load('state.json'), r = await run(s), t = text(r.byId);
  ok(r.byId.conn.textContent === 'live', 'state: conn live, got ' + r.byId.conn.textContent);
  ok(t.includes('added by operator (X-only trust)'), 'state: operator label');
  ok(t.includes('loose: tip has replies; a newer key event may exist'), 'state: loose warning');
  ok(t.includes('stale (withdrawn)'), 'state: stale label');
  ok(t.includes('.resides.inscribed.teaspoon.bullfrog') && !t.includes('~nacmev-doplyr-tapfyl-ricmud--sibnul-habsyp-dacwyt-ricmud'), 'state: mnemonym shown, @p hidden');
  ok(t.includes('@alice') && t.includes('203.0.113.7:31337') && t.includes('signed attestation'), 'state: handle, fief, provenance');
  ok(r.byId.banners.children.length === 0, 'state: no banners');
  ok(checkLinks(r.byId, 'state').length >= 12, 'state: links present');
  ok(buttons(r.byId, 'Accept').length === 1, 'state: one Accept button');
  // @p toggle
  r.byId['show-p'].checked = true; r.byId['show-p'].fire('change');
  ok(text(r.byId).includes('~nacmev-doplyr-tapfyl-ricmud--sibnul-habsyp-dacwyt-ricmud'), 'state: @p toggle');
  // actions carry the token and the contract's bodies
  buttons(r.byId, 'Accept')[0].fire('click'); await r.settle();
  buttons(r.byId, 'Recheck')[0].fire('click'); await r.settle();
  buttons(r.byId, 'Forget')[0].fire('click'); await r.settle();
  r.byId['add-in'].value = ' https://twitter.com/someone/status/2000000000000000255?s=20 ';
  r.byId['add-accept'].checked = true; r.byId['add-go'].fire('click'); await r.settle();
  r.byId['set-refresh'].value = '2'; r.byId['set-refresh-go'].fire('click'); await r.settle();
  r.byId['set-strict'].checked = true; r.byId['set-strict'].fire('change'); await r.settle();
  const want = [
    ['/apps/x/api/accept', { ship: s.ids[2].ship }], ['/apps/x/api/recheck', { ship: s.ids[0].ship }],
    ['/apps/x/api/forget', { ship: s.ids[0].ship }], ['/apps/x/api/add', { tip: '2000000000000000255', accept: true }],
    ['/apps/x/api/config', { refresh: 7200 }], ['/apps/x/api/config', { strict: true }]];
  ok(r.posts.length === want.length, 'state: ' + want.length + ' posts, got ' + r.posts.length);
  want.forEach((w, i) => {
    const p = r.posts[i] || {};
    ok(p.url === w[0] && p.body === JSON.stringify(w[1]), 'state: post ' + i + ' ' + p.url + ' ' + p.body);
    ok(p.headers && p.headers['x-csrf-token'] === s.csrf && p.headers['content-type'] === 'application/json', 'state: post ' + i + ' headers');
  });
  // csrf rotation: one retry with the fresh token
  r.rotate(); const n0 = r.posts.length;
  buttons(r.byId, 'Recheck')[1].fire('click'); await r.settle(); await r.settle();
  ok(r.posts.length === n0 + 2 && r.posts[n0 + 1].headers['x-csrf-token'] === 'rotated', 'state: csrf retry');
  // bad add inputs never post
  const n1 = r.posts.length;
  for (const bad of ['', 'abc', '0', '007', '9223372036854775808', '12345678901234567890', 'https://evil.example/a/status/5',
    'https://x.com.evil.example/a/status/5', 'https://x.com/a/status/5abc', 'javascript:alert(1)', '-5', '5.0', '１２３']) {
    r.byId['add-in'].value = bad; r.byId['add-go'].fire('click'); await r.settle();
  }
  ok(r.posts.length === n1, 'add: bad inputs rejected locally (' + (r.posts.length - n1) + ' sent)');
  for (const [good, id] of [['20', '20'], ['9223372036854775807', '9223372036854775807'], ['x.com/i/status/77', '77'],
    ['https://mobile.twitter.com/a_b/statuses/5/photo/1', '5'], ['https://x.com/i/web/status/123#m', '123']]) {
    r.byId['add-in'].value = good; r.byId['add-go'].fire('click'); await r.settle();
    const p = r.posts[r.posts.length - 1];
    ok(p.url.endsWith('/add') && JSON.parse(p.body).tip === id && typeof JSON.parse(p.body).tip === 'string', 'add: ' + good);
  }

  // --- empty
  r = await run(load('state-empty.json')); t = text(r.byId);
  ok(t.includes('No identities yet') && t.includes('not an %x key'), 'empty: texts');

  // --- trouble
  r = await run(load('state-trouble.json')); t = text(r.byId);
  ok(t.includes('TEST MODE') && t.includes('X endpoint changed or blocked') && t.includes('Not registered with Jael')
    && t.includes('does not match its keys in Jael'), 'trouble: four banners');
  ok(t.includes('thread valid (not attested)') && t.includes('forgotten') && t.includes('tip has replies (2)')
    && t.includes('tip accepted by operator') && t.includes('refused a competing tip'), 'trouble: labels');
  ok(buttons(r.byId, 'Accept anyway').length === 2 && buttons(r.byId, 'Unblock').length === 1, 'trouble: accept anyway + unblock');
  ok(r.byId['set-strict'].checked === true && r.byId['set-refresh'].value === '1', 'trouble: settings reflect state');
  buttons(r.byId, 'Accept anyway')[1].fire('click'); await r.settle();
  ok(r.posts.length === 1 && r.posts[0].body === '{"tip":"2000000000000000511","accept":true}', 'trouble: accept anyway body');
  checkLinks(r.byId, 'trouble');

  // --- hostile
  r = await run(load('state-hostile.json')); t = text(r.byId);
  ok(r.byId.conn.textContent === 'live', 'hostile: rendered');
  ok(t.includes('<script>alert(2)</script>'), 'hostile: markup kept as text');
  const links = checkLinks(r.byId, 'hostile');
  ok(links.length === 0, 'hostile: no link built from a non-numeric id (' + links.map(a => a.href).join(' ') + ')');
  ok(buttons(r.byId, 'Accept anyway').length === 0 && buttons(r.byId, 'Recheck').length === 1
    && buttons(r.byId, 'Accept').length === 0 && buttons(r.byId, 'Unblock').length === 1, 'hostile: no action on a malformed ship or tip');

  // --- guest
  r = await run(load('state.json'), { guest: true });
  ok(text(r.byId).includes('not logged in') && all(r.byId).some(n => n.tag === 'a' && n.href === '/~/login?redirect=/apps/x'), 'guest: login link');

  // --- static checks
  ok(!/innerHTML\s*=|outerHTML|insertAdjacentHTML|document\.write|\beval\(|new Function/.test(src), 'app.js: no HTML sink');
  ok(!/<script(?![^>]*\bsrc=)[^>]*>/.test(html) && !/<style|\sstyle=|\son\w+=/.test(html), 'index.html: nothing inline (CSP)');
  ok(!/(src|href)="(?!\/apps\/x\/)/.test(html), 'index.html: only /apps/x/ resources');
  ok(!/https?:\/\/(?!x\.com\/i\/)/.test(src.replace(/\/\/.*$/gm, '').replace(/URL_RE = .*$/m, '')), 'app.js: no other origin');
  console.log(failed ? failed + ' FAILED' : 'ALL OK');
  process.exit(failed ? 1 : 0);
})().catch(e => { console.log('CRASH', e); process.exit(1); });
