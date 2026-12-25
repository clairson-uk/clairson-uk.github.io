(function () {
  'use strict';
  if (window.__phoneApp || window.top !== window || !/^www\.phonetest\.test$/.test(location.hostname)) return;
  window.__phoneApp = 1;
  var d = document, IOS = !!(window.__PHONE && window.__PHONE.os === 'ios'), API = 'https://www.phonetest.test', MAIL = 'hello@phonetest.test';
  var P = function (n) { var c = window.Capacitor; return c && c.Plugins && c.Plugins[n]; };
  try { Object.defineProperty(navigator, 'standalone', { configurable: true, get: function () { return true; } }); } catch (e) {}
  function toast(m) {
    var x = d.getElementById('phtoast');
    if (!x) { x = d.createElement('div'); x.id = 'phtoast'; x.setAttribute('role', 'status'); x.style.cssText = 'position:fixed;left:16px;right:16px;bottom:calc(96px + env(safe-area-inset-bottom,0px));margin:auto;width:fit-content;max-width:calc(100% - 32px);box-sizing:border-box;z-index:2147480000;background:#FFD43B;color:#111;border-radius:14px;padding:12px 16px;font:600 15px/1.35 Inter,system-ui,sans-serif;text-align:center;box-shadow:0 10px 34px rgba(0,0,0,.5);transition:opacity .2s,visibility .2s;opacity:0;visibility:hidden;pointer-events:none;text-wrap:balance'; d.body.appendChild(x); }
    x.textContent = m; void x.offsetWidth; x.style.opacity = 1; x.style.visibility = 'visible'; clearTimeout(x._t); x._t = setTimeout(function () { x.style.opacity = 0; x.style.visibility = 'hidden'; }, 3600);
  }
  window.phoneToast = toast;
  var STAY = { 'lp-dev': 1, 'lp-ref': 1, 'test-only': 1 };
  function tok() { try { return JSON.parse(localStorage.getItem('lp-tok') || 'null'); } catch (e) { return null; } }
  function kept() { try { return JSON.parse(decodeURIComponent((d.cookie.match(/(?:^|; )lp_keep=([^;]*)/) || [])[1] || '')) || {}; } catch (e) { return {}; } }
  function mark(t) { var s = String(t || ''), h = 5381, i = 0; for (; i < s.length; i++) h = (h * 33 ^ s.charCodeAt(i)) >>> 0; return s ? h.toString(36) : ''; }
  function stay() { try { return localStorage.getItem('ph-id') || ''; } catch (e) { return ''; } }
  function forget() { var F = P('Phone'), m = mark(stay()) + '.' + mark(tok() || kept().t); try { localStorage.removeItem('ph-id'); } catch (e) {} if (F) F.forget({ mark: m }).catch(function () {}); }
  function empty() {
    var own = kept().d; try { Object.keys(localStorage).forEach(function (k) { if (!STAY[k]) localStorage.removeItem(k); }); sessionStorage.clear(); } catch (e) {}
    ['/', '/pro', '/pro/'].forEach(function (p) { ['', '; domain=phonetest.test'].forEach(function (h) { d.cookie = 'lp_keep=; path=' + p + '; max-age=0' + h; }); });
    if (own) d.cookie = 'lp_keep=' + encodeURIComponent(JSON.stringify({ d: own })) + '; path=/pro/; max-age=34560000; SameSite=Lax; Secure';
  }
  var gone = String((window.__PHONE && window.__PHONE.left) || '').split('.'), same = function (v, m) { return !!m && mark(v) === m; };
  if (same(stay(), gone[0]) || same(tok(), gone[1]) || same(kept().t, gone[1])) empty();
  try { if (!stay()) localStorage.setItem('ph-id', Math.random().toString(36).slice(2) + Date.now().toString(36)); } catch (e) {}
  addEventListener('click', function (e) { if (e.target && e.target.closest && e.target.closest('#lv-go')) forget(); }, true);
  var running=0,MONEY=/£ ?\d/;function noMoney(t){return t}function yesFirst(){return Promise.resolve(true)}
  function shut(){var x=d.getElementById('phs');if(!x)return false;x.remove();return true}
  window.phoneBack=function(){return shut()||shutView()?1:0};
  function sheet(l,h){shut();var x=d.createElement('div');x.id='phs';x.setAttribute('role','dialog');x.style.cssText='position:fixed;left:0;right:0;bottom:0;z-index:99;background:#1b2036;color:#fff;padding:20px 20px 60px';x.innerHTML=h;d.body.appendChild(x);return x}
  var B = 1572864;
  function b64(bl) { return new Promise(function (ok, no) { var r = new FileReader(); r.onload = function () { ok(String(r.result).split(',')[1] || ''); }; r.onerror = function () { no(r.error); }; r.readAsDataURL(bl); }); }
  function clean(n) { return String(n || 'phone-test').replace(/[^A-Za-z0-9._-]+/g, '-').replace(/^[-.]+/, '').slice(-80) || 'phone-test'; }
  var EXT = { 'image/png': 'png', 'image/jpeg': 'jpg', 'image/webp': 'webp', 'video/mp4': 'mp4', 'video/webm': 'webm', 'video/quicktime': 'mov', 'text/calendar': 'ics', 'application/pdf': 'pdf' };
  function toPhone(bl, name) {
    var F = P('Filesystem'), type = (bl.type || '').split(';')[0]; name = clean(name); if (!/\.[a-z0-9]{2,5}$/i.test(name) && EXT[type]) name += '.' + EXT[type];
    var path = 'out/' + name, at = 0, uri = '';
    if (!F) return Promise.reject(new Error('no phone'));
    function next() {
      if (at && at >= bl.size) return Promise.resolve({ uri: uri, name: name, type: type });
      var part = bl.slice(at, at + B), first = at === 0; at += B;
      return b64(part).then(function (s) { return first ? F.writeFile({ path: path, directory: 'CACHE', data: s, recursive: true }).then(function (r) { uri = r.uri; }) : F.appendFile({ path: path, directory: 'CACHE', data: s }); }).then(next);
    }
    return next();
  }
  function days(t) {
    var out = [], e = null, ring = 0;
    t.replace(/\r?\n[ \t]/g, '').split(/\r?\n/).forEach(function (l) {
      var m = l.match(/^([A-Z-]+)(?:;[^:]*)?:(.*)$/), k = m && m[1], v = m ? m[2].replace(/\\(.)/g, function (_, c) { return /n/i.test(c) ? '\n' : c; }).trim() : '';
      if (k === 'BEGIN' && v === 'VEVENT') { e = { id: '', title: '', notes: '', start: '', end: '', ring: false }; return; }
      if (!e || !k) return;
      if (k === 'BEGIN' && v === 'VALARM') { ring = 1; e.ring = true; } else if (k === 'END' && v === 'VALARM') ring = 0;
      else if (k === 'END' && v === 'VEVENT') { if (/^\d{8}/.test(e.start)) out.push(e); e = null; }
      else if (!ring) { if (k === 'UID') e.id = v; if (k === 'SUMMARY') e.title = v; if (k === 'DESCRIPTION') e.notes = v; if (k === 'DTSTART') e.start = v; if (k === 'DTEND') e.end = v; }
    });
    return out;
  }
  function dayName(v) { return new Date(+v.slice(0, 4), v.slice(4, 6) - 1, +v.slice(6, 8)).toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long' }); }
  function addDays(bl) {
    return bl.text().then(function (t) {
      var L = days(t), n = L.length, K = 'ph-cal', had = []; if (!n) throw new Error('no dates'); try { had = JSON.parse(localStorage.getItem(K)) || []; } catch (e) {}
      var again = L.some(function (x) { return x.id && had.indexOf(x.id) > -1; });
      var x = sheet('Add to your calendar', '<h3></h3><p></p><div class="tw"><button type="button" class="n">Not now</button><button type="button" class="y">Add</button></div>');
      x.querySelector('h3').textContent = n > 1 ? 'Add ' + n + ' dates to your calendar?' : 'Add this to your calendar?';
      x.querySelector('p').textContent = (n > 1 ? 'The first is ' + dayName(L[0].start) + ', the last is ' + dayName(L[n - 1].start) + '.' : L[0].title + ', ' + dayName(L[0].start) + '.') + (again ? ' You\'ve added this before, so it would be in there twice.' : '');
      x.querySelector('.n').onclick = function () { shut(); };
      x.querySelector('.y').onclick = function () {
        shut(); P('Phone').addDays({ days: L }).then(function () {
          try { localStorage.setItem(K, JSON.stringify(had.concat(L.map(function (x) { return x.id; })).slice(-300))); } catch (e) {}
          toast(n > 1 ? n + ' dates are in your calendar.' : 'It\'s in your calendar.');
        }, function (e) { toast(/allowed/.test(e && e.message || '') ? 'Your phone said no. In Settings, let Phone Test add to your calendar.' : 'That didn\'t save. Try once more.'); });
      };
    });
  }
  function openDays(bl, name) { return toPhone(bl, name).then(function (f) { return P('Phone').openDays({ uri: f.uri }).catch(function () { return shareFile(f).catch(quiet); }); }); }
  function quiet(e) { if (!/cancel/i.test(e && e.message || '')) toast('That didn\'t open. Try once more.'); }
  function shareFile(f, title) { return P('Share').share({ title: title || f.name, files: [f.uri], dialogTitle: 'Send it to' }); }
  function save(bl, name) {
    if (/^text\/calendar/.test(bl.type || '')) return (IOS ? addDays(bl) : openDays(bl, name)).catch(function () { toast('That didn\'t save. Try once more.'); });
    return toPhone(bl, name).then(function (f) {
      if (!/^(image|video)\//.test(f.type)) return shareFile(f).catch(quiet);
      return P('Phone').savePhoto({ uri: f.uri, name: f.name, type: f.type }).then(function () { toast(/^video/.test(f.type) ? 'Video saved to your phone.' : 'Picture saved to your phone.'); }, function () { return shareFile(f).catch(quiet); });
    }).catch(function () { toast('That didn\'t save. Try once more.'); });
  }
  function isFile(a) { return !!(a && a.hasAttribute && a.hasAttribute('download') && /^(blob:|data:)/.test(a.href)); }
  function saveLink(a) { var n = a.getAttribute('download'); fetch(a.href).then(function (r) { return r.blob(); }).then(function (b) { return save(b, n); }).catch(function () { toast('That didn\'t save. Try once more.'); }); }
  d.addEventListener('click', function (e) { var q = d.getElementById('la-q'); if (q && !q.value.trim() && e.target && e.target.closest && e.target.closest('#la-go')) q.focus(); });
  addEventListener('click', function (e) { var a = e.target && e.target.closest && e.target.closest('a[download]'); if (isFile(a)) { e.preventDefault(); e.stopPropagation(); saveLink(a); } }, true);
  var tap = HTMLAnchorElement.prototype.click;
  HTMLAnchorElement.prototype.click = function () { if (isFile(this) && !this.isConnected) { saveLink(this); return; } return tap.apply(this, arguments); };
  if (!navigator.share) {
    var share = function (o) {
      o = o || {}; var fs = o.files || [];
      return Promise.all(fs.map(function (f) { return toPhone(f, f.name); })).then(function (L) {
        var x = { dialogTitle: 'Send it to' }; if (o.title) x.title = o.title; if (o.text) x.text = o.text; if (o.url) x.url = new URL(o.url, location.href).href; if (L.length) x.files = L.map(function (f) { return f.uri; });
        return P('Share').share(x);
      }).then(function () {}, function (err) { if (/cancel/i.test(err && err.message || '')) throw new DOMException('Share canceled', 'AbortError'); throw err; });
    };
    try { Object.defineProperty(navigator, 'share', { configurable: true, value: share }); Object.defineProperty(navigator, 'canShare', { configurable: true, value: function (o) { return !!(o && (o.files || o.text || o.url || o.title)); } }); } catch (e) {}
  }
  var open = window.open, view = null;
  function shutView() { if (!view) return false; var v = view; view = null; v.f.remove(); v.t.remove(); if (v.was && v.was.isConnected) try { v.was.focus({ preventScroll: true }); } catch (e) {} return true; }
  function paper(w) { var c = w.document.documentElement.cloneNode(true); [].forEach.call(c.querySelectorAll('button,script,base'), function (e) { e.remove(); }); return '<!DOCTYPE html>' + c.outerHTML; }
  function sharePage(b) {
    if (!view || b.disabled) return; var w = view.f.contentWindow, n = w.document.title || 'Your page', done = function () { b.disabled = false; b.textContent = 'Share'; }; b.disabled = true; b.textContent = 'One moment';
    var h = paper(w); P('Phone').pdf({ title: n, name: clean(n) + '.pdf', html: h }).then(function (f) { done(); return shareFile(f, n); }, function () { done(); return P('Phone').print({ title: n, html: h }); }).catch(quiet);
  }
  function showView(f, title) {
    shutView(); var t = d.createElement('div'), b = 'calc(60px + env(safe-area-inset-top,0px))', s = 'min-height:44px;padding:0 16px;border-radius:999px;border:1px solid #ffffff40;background:#1b2036;color:#fff;font:600 15px Inter,system-ui,sans-serif'; t.id = 'phv'; t.setAttribute('role', 'dialog'); t.setAttribute('aria-label', title);
    t.style.cssText = 'position:fixed;inset:0;z-index:2147480000;background:#fff'; t.innerHTML = '<div style="position:absolute;inset:0 0 auto;height:' + b + ';box-sizing:border-box;padding:calc(8px + env(safe-area-inset-top,0px)) 12px 8px;background:#0f1222;display:flex;justify-content:space-between"><button type="button" style="' + s + '">← Back</button><button type="button" class="phsh" style="' + s + '">Share</button></div>';
    view = { f: f, t: t, was: d.activeElement }; f.removeAttribute('aria-hidden'); f.title = title; f.style.cssText = 'position:fixed;left:0;top:' + b + ';width:100%;height:calc(100% - 60px - env(safe-area-inset-top,0px));border:0;background:#fff;z-index:2147480001'; d.body.insertBefore(t, f); var x = t.querySelector('button'), y = t.querySelector('.phsh'); x.onclick = shutView; y.onclick = function () { sharePage(y); }; x.focus({ preventScroll: true });
  }
  window.open = function (u) {
    if (u && u !== 'about:blank') {
      var l, h = '', t = ''; try { l = new URL(u, location.href); h = '.' + l.hostname; t = l.pathname; } catch (e) {}
      if (!(h === '.billing.pay.test' && t.startsWith('/p/login/')) && (h.endsWith('.pay.test') || (h.endsWith('.phonetest.test') && t.startsWith('/pricing')))) { toast('Plans aren\'t sold in the app.'); return null; }
      return open.apply(window, arguments);
    }
    var f = d.createElement('iframe'), sent = 0; f.setAttribute('aria-hidden', 'true'); f.style.cssText = 'position:fixed;left:-9999px;top:0;width:800px;height:1100px;border:0'; d.body.appendChild(f);
    var w = f.contentWindow; w.document.open(); w.document.write('<!DOCTYPE html><html lang="en-GB"><head><meta charset="utf-8"><base target="_blank"></head><body></body></html>'); w.document.close();
    w.print = function () {
      sent = 1; var t = w.document.title || 'Phone Test';
      P('Phone').print({ title: t, html: paper(w) }).catch(function () { toast('That didn\'t open. Try once more.'); }); setTimeout(function () { if (!view || view.f !== f) f.remove(); }, 1500);
    };
    var look = function () { if (!sent && f.isConnected && !(view && view.f === f) && w.document.body && w.document.body.textContent.trim()) showView(f, w.document.title || 'Your page'); };
    setTimeout(function () { if ([].some.call(w.document.querySelectorAll('button'), function (e) { return e.getClientRects().length; })) look(); }, 30); setTimeout(look, 1500);
    return w;
  };
  var n = 0, asked = function () { try { return localStorage.getItem('ph-ping'); } catch (e) { return '1'; } };
  function ask() {
    if (asked() || d.getElementById('phs') || !d.body) return; var keep = function (v) { try { localStorage.setItem('ph-ping', v); } catch (e) {} };
    var x = sheet('Tell you when it is done', '<h3>Want a ping when it\'s ready?</h3><p>Close the app and get on with your day. Your phone tells you when your job has finished.</p><div class="tw"><button type="button" class="n">Not now</button><button type="button" class="y">Yes please</button></div>', function () { keep('no'); });
    x.querySelector('.y').onclick = function () { keep('yes'); shut(); P('Phone').askNotify().catch(function () {}); }; x.querySelector('.n').onclick = function () { keep('no'); shut(); };
  }
  var late = {}, clean0 = 0;
  function start0() { if (!clean0 && P('Phone')) { clean0 = 1; P('Phone').jobEnd({ all: true }).catch(function () {}); } }
  function job(label) {
    start0(); var id = 'j' + (++n), on = 1, tell = function (x) { if (!on) return; on = 0; x.id = id; x.label = label; P('Phone').jobEnd(x).catch(function () {}); };
    P('Phone').jobStart({ id: id, label: label }).catch(function () {}); setTimeout(function () { tell({ quiet: true }); }, 13 * 6e4);
    var end = function (j) { tell({ ok: !!j && !j.error, wait: !!(j && j.start) }); }; end.on = function () { return on; }; return end;
  }
  d.addEventListener('DOMContentLoaded', start0);
  var F0 = window.fetch;
  window.fetch = function (u, o) {
    var me = this === undefined ? window : this, args = arguments, b = null;
    var again = typeof u === 'string' && P('Phone') && /\/pro\/result\?pid=([\w-]+)/.exec(u);
    if (again) { var id = again[1], got = F0.apply(me, args), end0 = late[id] || (late[id] = job('Your job')); got.then(function (x) { return x.clone().json(); }).then(function (x) { if (x && x.ok && x.res) { end0(x.res); delete late[id]; } }).catch(function () {}); return got; }
    try { if (typeof u === 'string' && u.indexOf('/pro/try') > 0 && o && typeof o.body === 'string') b = JSON.parse(o.body); } catch (e) {}
    if (!b || b.auth || !(b.tool || b.who === 'find' || b.who === 'brief')) return F0.apply(me, args);
    if (navigator.onLine === false) return Promise.resolve(new Response(JSON.stringify({ error: 'No internet just now, so nothing was sent. Check your wifi or signal, then try again.' }), { headers: { 'Content-Type': 'application/json' } }));
    return yesFirst().then(function (yes) {
      if (!yes) return new Response(JSON.stringify({ error: 'Your job needs your yes first. Nothing was sent.' }), { headers: { 'Content-Type': 'application/json' } });
      var r = F0.apply(me, args);
      running++; var over = function () { running--; }; r.then(function (x) { x.clone().text().then(over, over); }, over);
      if (b.ui === 3 && b.who && b.tool && P('Phone')) {
        var end = job(String(b.label || 'Your job').replace(/\s*\(sample\)$/, '').slice(0, 60)), lost = function () { if (b.pid) late[b.pid] = end; else end(null); };
        setTimeout(function () { if (end.on()) ask(); }, 3500);
        r.then(function (x) { return x.clone().json(); }).then(end, lost);
      }
      return r.then(plainWords);
    });
  };
  function plainWords(x) {
    return x.clone().json().then(function (j) { if (!j || !j.error || !MONEY.test(j.error)) return x; j.error = (noMoney(j.error) + ' ').trim(); return new Response(JSON.stringify(j), { status: x.status, headers: { 'Content-Type': 'application/json' } }); }, function () { return x; });
  }
})();
