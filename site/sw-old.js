const BOX = 'lp3';
self.addEventListener('install', e => self.skipWaiting());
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
  e.respondWith(fetch(q, { cache: 'no-cache' }).then(r => { e.waitUntil(keep(q, r.clone())); return r; }).catch(() => caches.match(q.mode === 'navigate' ? u.origin + u.pathname : q)));
});
