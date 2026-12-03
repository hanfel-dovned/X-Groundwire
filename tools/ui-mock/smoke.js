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
    setTimeout: (f, ms) => { timers.push(f); return timers.length; }, clearTimeout() {}, navigator: opts.navigator,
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
    ok(/^https:\/\/x\.com\/(i\/(status|user)\/[1-9][0-9]{0,18}|[A-Za-z0-9_]{1,15})$/.test(a.href), name + ': link href ' + a.href);
    ok(a.rel === 'noopener noreferrer' && a.target === '_blank', name + ': link rel/target');
  });
  const bad = all(byId).filter(n => !['#text', 'a', 'span', 'div', 'p', 'button', 'table', 'thead', 'tbody', 'tr', 'th', 'td', 'ul', 'li',
    'input', 'section', 'h2', 'main', 'header', 'footer', 'label', 'h1', 'wbr'].includes(n.tag));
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
      const h = i.handle || (i.x && i.x.handle);
      if (h) ok(t.includes('@' + h), 'live: handle of ' + i.ship);
      if (i.fief) ok(t.includes(i.fief), 'live: fief of ' + i.ship);
    });
    ok(!t.includes('undefined') && !t.includes('NaN') && !t.includes('[object'), 'live: no undefined/NaN/[object in the page text');
    const o = s.own || {};
    if (o.nym) ok(r.byId.own.textContent.includes('Groundwire ID' + o.nym) && r.byId.foot.textContent === o.nym, 'live: own mnemonym in the card and footer');
    if (o.handle) ok(r.byId.own.textContent.includes('@' + o.handle), 'live: own handle');
    ['root', 'tip', 'author', 'fief'].forEach(k => { if (o[k]) ok(r.byId.own.textContent.includes(o[k]), 'live: own ' + k); });
    ok(!/strict|loose/i.test(t), 'live: no strict/loose wording');
    if (s.test) ok(/test mode/i.test(t), 'live: test-mode banner');
    if (s.registered === false) ok(/not registered with Jael/i.test(t), 'live: unregistered banner');
    // --print: what the page shows, as text (the own card's rows, then one line per table row)
    if (process.argv.includes('--print')) {
      const rows = n => { const o = []; n.walk(x => { if (x.tag === 'tr') o.push(x.children.map(c => c.textContent).join(' | ')); }); return o; };
      console.log('own card: ' + r.byId.own.children.map(c => c.textContent).join(' / '));
      rows(r.byId.ids).forEach(l => console.log('identities: ' + l));
    }
    console.log(failed ? failed + ' FAILED (live)' : 'LIVE OK: ' + (s.ids || []).length + ' peers, ' +
      (s.adds || []).length + ' add-log entries, ' + (s.cold || []).length + ' cold entries rendered');
    process.exit(failed ? 1 : 0);
  }
  // --- normal sample
  let s = load('state.json'), r = await run(s), t = text(r.byId), own = r.byId.own.textContent;
  ok(r.byId.conn.textContent === 'live', 'state: conn live, got ' + r.byId.conn.textContent);
  ok(t.includes('added by operator (X-only trust)'), 'state: operator label');
  ok(t.includes('stale (withdrawn)'), 'state: stale label');
  ok(t.includes('.resides.inscribed.teaspoon.bullfrog') && !t.includes('~nacmev-doplyr-tapfyl-ricmud--sibnul-habsyp-dacwyt-ricmud'), 'state: mnemonym shown, @p hidden');
  ok(t.includes('@alice') && t.includes('203.0.113.7:31337') && t.includes('signed attestation'), 'state: handle, fief, provenance');
  ok(t.includes('ignored a later competing key post'), 'state: fork loser note');
  ok(r.byId.banners.children.length === 0, 'state: no banners');
  // own identity card
  ok(own.includes('Groundwire ID') && own.includes(s.own.nym) && !own.includes('Ship') && !own.includes(s.own.ship), 'own: Groundwire ID is the mnemonym, no @p');
  ['@sampel_gw', 'Sam P.', s.own.author, s.own.root, s.own.tip, 'Tue Nov 24 09:15:00 +0000 2026', 'Key events2',
    'Thread life / rift2 / 0', 'Jael life / rift2 / 0 match', '198.51.100.20:31337', 'Last checked10 min ago', 'verified',
    '3 replies on X'].forEach(w => ok(own.includes(w), 'own: shows ' + w));
  ok(!/strict|warn|accept/i.test(own) && !all({ o: r.byId.own }).some(n => /warn/.test(n.className || '')), 'own: no reply warning');
  const hrefs = all(r.byId).filter(n => n.tag === 'a').map(a => a.href);
  ['https://x.com/sampel_gw', 'https://x.com/i/status/' + s.own.root, 'https://x.com/i/status/' + s.own.tip,
    'https://x.com/i/user/' + s.own.author, 'https://x.com/alice'].forEach(h => ok(hrefs.includes(h), 'state: link ' + h));
  ok(r.byId.foot.textContent === s.own.nym, 'state: footer shows the mnemonym, got ' + r.byId.foot.textContent);
  ok(r.byId.health.textContent.includes('Fetch tokens57 of 60') && !/strict|not reported/i.test(r.byId.health.textContent), 'state: health tokens, no strict');
  ok(checkLinks(r.byId, 'state').length >= 16, 'state: links present');
  ok(!/strict|accept|loose/i.test(t.replace('cannot yet accept', '')), 'state: no strict/accept/loose wording');
  ok(buttons(r.byId, 'Accept').length === 0 && buttons(r.byId, 'Accept anyway').length === 0, 'state: no Accept button');
  ok(!('set-strict' in r.byId) && !('add-accept' in r.byId), 'index.html: strict and accept controls gone');
  ok(html.includes('If the author posted two\n      competing key posts, the earlier one wins.'), 'index.html: fork note');
  // the mnemonym is a copy button
  ok(buttons(r.byId, s.own.nym).length === 1 && buttons(r.byId, s.ids[0].nym).length === 1, 'state: mnemonym click-to-copy');
  buttons(r.byId, s.own.nym)[0].fire('click');     // no clipboard here: must not throw
  // @p toggle is global: own card, table, footer
  r.byId['show-p'].checked = true; r.byId['show-p'].fire('change');
  ok(r.byId.ids.textContent.includes('~nacmev-doplyr-tapfyl-ricmud--sibnul-habsyp-dacwyt-ricmud') && r.byId.ids.textContent.includes(s.ids[0].nym), 'state: @p toggle, table');
  ok(r.byId.own.textContent.includes(s.own.ship) && r.byId.own.textContent.includes(s.own.nym), 'state: @p toggle, own card');
  ok(r.byId.foot.textContent.includes(s.own.ship) && r.byId.foot.textContent.includes(s.own.nym), 'state: @p toggle, footer');
  // actions carry the token and the contract's bodies
  buttons(r.byId, 'Recheck')[0].fire('click'); await r.settle();
  buttons(r.byId, 'Forget')[0].fire('click'); await r.settle();
  r.byId['add-in'].value = ' https://twitter.com/someone/status/2000000000000000255?s=20 ';
  r.byId['add-go'].fire('click'); await r.settle();
  r.byId['set-refresh'].value = '2'; r.byId['set-refresh-go'].fire('click'); await r.settle();
  const want = [
    ['/apps/x/api/recheck', { ship: s.ids[0].ship }],
    ['/apps/x/api/forget', { ship: s.ids[0].ship }], ['/apps/x/api/add', { tip: '2000000000000000255' }],
    ['/apps/x/api/config', { refresh: 7200 }]];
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
    const p = r.posts[r.posts.length - 1], body = JSON.parse(p.body);
    ok(p.url.endsWith('/add') && body.tip === id && typeof body.tip === 'string' && Object.keys(body).length === 1, 'add: ' + good);
  }

  // --- empty
  r = await run(load('state-empty.json')); t = text(r.byId);
  ok(t.includes('No identities yet') && t.includes('not an %x key'), 'empty: texts');
  ok(r.byId.own.textContent.includes('Groundwire ID~zod') && r.byId.foot.textContent === '~zod', 'empty: a ship with no mnemonym shows its @p');
  ok(!r.byId.health.textContent.includes('Fetch tokens'), 'empty: no token row when the agent reports none');

  // --- trouble
  r = await run(load('state-trouble.json')); t = text(r.byId);
  ok(t.includes('TEST MODE') && t.includes('X endpoint changed or blocked') && t.includes('Not registered with Jael')
    && t.includes('does not match its keys in Jael'), 'trouble: four banners');
  ok(t.includes('thread valid (not attested)') && t.includes('forgotten') && t.includes('the earlier one wins (conflict)'), 'trouble: labels');
  ok(r.byId.own.textContent.includes('none (cannot be reached first)') && r.byId.own.textContent.includes('Last checked\u2014')
    && r.byId.own.textContent.includes('mismatch') && r.byId.own.textContent.includes('failed'), 'trouble: own card');
  ok(buttons(r.byId, 'Accept anyway').length === 0 && buttons(r.byId, 'Unblock').length === 1, 'trouble: unblock, no accept');
  ok(r.byId['set-refresh'].value === '1', 'trouble: settings reflect state');
  ok(!/strict|accept anyway|loose|unsettled/i.test(t), 'trouble: no strict wording');
  checkLinks(r.byId, 'trouble');

  // --- hostile
  s = load('state-hostile.json'); r = await run(s); t = text(r.byId);
  ok(r.byId.conn.textContent === 'live', 'hostile: rendered');
  ok(t.includes('<script>alert(2)</script>') && r.byId.own.textContent.includes('@<img src=x onerror=alert(1)>'), 'hostile: markup kept as text');
  ok(r.byId.own.textContent.includes('evil <img') && r.byId.ids.textContent.includes('@a/../../evil.example'), 'hostile: name and path handle shown as text');
  ok(!/[\u0000-\u0009\u000b-\u001f\u202a-\u202e\u2066-\u2069]/.test(t), 'hostile: control and bidi-override characters dropped');
  ok(!t.includes('A'.repeat(257)) && !t.includes('B'.repeat(60)), 'hostile: long strings are cut');
  const links = checkLinks(r.byId, 'hostile');
  ok(links.length === 1 && links[0].href === 'https://x.com/i/user/88', 'hostile: no link from a malformed id or handle (' + links.map(a => a.href).join(' ') + ')');
  ok(buttons(r.byId, 'Accept anyway').length === 0 && buttons(r.byId, 'Recheck').length === 4
    && buttons(r.byId, 'Accept').length === 0 && buttons(r.byId, 'Unblock').length === 1, 'hostile: no action on a malformed ship or tip');
  ok(!t.includes('undefined') && !t.includes('NaN') && !t.includes('[object'), 'hostile: no undefined/NaN/[object');
  r.byId['show-p'].checked = true; r.byId['show-p'].fire('change');
  ok(r.byId.conn.textContent === 'live' && checkLinks(r.byId, 'hostile+p').length === 1, 'hostile: @p toggle');

  // --- missing fields: dashes, no crash
  r = await run(load('state-missing.json')); t = text(r.byId);
  ok(r.byId.conn.textContent === 'live', 'missing: rendered, got ' + r.byId.conn.textContent);
  ok(!t.includes('undefined') && !t.includes('NaN') && !t.includes('[object') && !t.includes('null'), 'missing: no undefined/NaN/null in the page text');
  ['Groundwire ID\u2014', 'X account\u2014', 'X user id\u2014', 'Root post\u2014', 'Newest key post\u2014', 'Key events\u2014',
    'Thread life / rift\u2014 / \u2014', 'Jael life / rift\u2014 / \u2014', 'Last checked\u2014'].forEach(w =>
    ok(r.byId.own.textContent.includes(w), 'missing: own ' + w));
  ok(r.byId.foot.textContent === '\u2014' && checkLinks(r.byId, 'missing').length === 0, 'missing: footer dash, no links');

  // --- guest
  r = await run(load('state.json'), { guest: true });
  ok(text(r.byId).includes('not logged in') && all(r.byId).some(n => n.tag === 'a' && n.href === '/~/login?redirect=/apps/x'), 'guest: login link');

  // --- static checks
  ok(!/innerHTML\s*=|outerHTML|insertAdjacentHTML|document\.write|\beval\(|new Function/.test(src), 'app.js: no HTML sink');
  ok(!/<script(?![^>]*\bsrc=)[^>]*>/.test(html) && !/<style|\sstyle=|\son\w+=/.test(html), 'index.html: nothing inline (CSP)');
  ok(!/(src|href)="(?!\/apps\/x\/)/.test(html), 'index.html: only /apps/x/ resources');
  ok(!/https?:\/\/(?!x\.com\/)/.test(src.replace(/\/\/.*$/gm, '').replace(/URL_RE = .*$/m, '')), 'app.js: no other origin');
  console.log(failed ? failed + ' FAILED' : 'ALL OK');
  process.exit(failed ? 1 : 0);
})().catch(e => { console.log('CRASH', e); process.exit(1); });
