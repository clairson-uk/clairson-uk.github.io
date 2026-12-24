const BOX = 'lp3';
self.addEventListener('install', e => { self.skipWaiting(); e.waitUntil(warm()); });
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(n => n !== BOX).map(n => caches.delete(n)))).then(() => self.clients.claim())));
const keep = async (q, r) => {
  if (!r || r.status !== 200 || r.type === 'opaque') return;
  const u = new URL(q.url);
  try {
    const b = await caches.open(BOX);
    await b.put(q.mode === 'navigate' ? u.origin + u.pathname : q, r);
    if (u.searchParams.has('v')) for (const o of await b.keys()) { const x = new URL(o.url); if (x.pathname === u.pathname && x.search !== u.search) await b.delete(o); }
  } catch (err) { /* no room: the page still works */ }
};
const MARK = new TextEncoder().encode('<!--open-->');
const at = b => { for (let i = 0, n = Math.min(b.length - MARK.length, 60000); i <= n; i++) { let j = 0; while (j < MARK.length && b[i + j] === MARK[j]) j++; if (j === MARK.length) return i + j; } return -1; };
const warm = async () => { try {
  const home = self.location.origin + '/pro/', b = await caches.open(BOX), hit = await b.match(home);
  if (hit && at(new Uint8Array(await hit.arrayBuffer())) > 0) return;
  const r = await fetch(home, { cache: 'no-cache' }); if (r.status === 200) await b.put(home, r);
} catch (err) { /* next time */ } };
const openPage = async (e, q, home) => {
  const net = fetch(q, { cache: 'no-cache' });
  e.waitUntil(net.then(r => keep(q, r.clone())).catch(() => {}));
  let over; e.waitUntil(new Promise(ok => { over = ok; }));
  const hit = await caches.match(home).catch(() => null), plain = () => { over(); return net.catch(async () => (await caches.match(home)) || Response.error()); };
  if (!hit || typeof ReadableStream !== 'function') return plain();
  const old = new Uint8Array(await hit.arrayBuffer()), cut = at(old);
  if (cut < 0) return plain();
  const h = new Headers({ 'Content-Type': 'text/html; charset=utf-8' });
  for (const k of ['x-content-type-options', 'referrer-policy']) if (hit.headers.get(k)) h.set(k, hit.headers.get(k));
  let stop = false;
  return new Response(new ReadableStream({
    async start(c) {
      c.enqueue(old.slice(0, cut));
      let sent = false;
      try {
        const r = await Promise.race([net, new Promise((ok, no) => setTimeout(() => no(new Error('slow')), 6000))]);
        if (r.status !== 200 || !r.body) throw new Error('not the page');
        const rd = r.body.getReader(); let head = new Uint8Array(0);
        for (;;) {
          const { done, value } = await rd.read(); if (stop) { over(); return rd.cancel().catch(() => {}); }
          if (done) break;
          if (sent) { c.enqueue(value); continue; }
          const j = new Uint8Array(head.length + value.length); j.set(head); j.set(value, head.length); head = j;
          const k = at(head); if (k >= 0) { sent = true; c.enqueue(head.slice(k)); } else if (head.length > 60000) throw new Error('no marker');
        }
        if (!sent) throw new Error('no marker');
      } catch (err) {
        over(); if (stop) return;
        if (sent) return c.error(err);
        c.enqueue(old.slice(cut));
      }
      over(); if (!stop) c.close();
    },
    cancel() { stop = true; over(); }
  }), { status: 200, headers: h });
};
self.addEventListener('fetch', e => {
  const q = e.request; if (q.method !== 'GET' || q.headers.has('range')) return;
  const u = new URL(q.url); if (u.origin !== location.origin) return;
  if (/^\/pro\/(crew|music)\//.test(u.pathname)) return;
  const fixed = /^\/(fonts|world\/assets)\//.test(u.pathname), asked = u.searchParams.has('v') && q.mode !== 'navigate';
  if (fixed || asked) {
    e.respondWith(caches.match(q).then(hit => {
      if (hit) { if (!fixed) e.waitUntil(fetch(q, { cache: 'no-cache' }).then(r => keep(q, r)).catch(() => {})); return hit; }
      return fetch(q).then(r => { e.waitUntil(keep(q, r.clone())); return r; });
    }));
    return;
  }
  if (q.mode === 'navigate' && u.pathname === '/pro/') { e.respondWith(openPage(e, q, u.origin + u.pathname)); return; }
  e.respondWith(fetch(q, { cache: 'no-cache' }).then(r => { e.waitUntil(keep(q, r.clone())); return r; }).catch(() => caches.match(q.mode === 'navigate' ? u.origin + u.pathname : q)));
});
