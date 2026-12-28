// Garde le jeu sur le téléphone. Les gros fichiers portent leur empreinte dans leur nom : ils ne changent jamais, on les prend
// donc d'abord ici. La page, elle, vient toujours d'internet quand il y en a : c'est ainsi que les mises à jour arrivent.
const BOITE = 'ile-1';
const GROS = /\/(jeu|moteur)-[0-9a-f]+\./;

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));

self.addEventListener('fetch', (e) => {
	const r = e.request;
	const u = new URL(r.url);
	if (r.method !== 'GET' || u.origin !== location.origin) return;
	e.respondWith((async () => {
		const boite = await caches.open(BOITE);
		if (GROS.test(u.pathname)) {
			const la = await boite.match(r, { ignoreSearch: true });
			if (la) return la;
			const n = await fetch(r);
			if (n.ok) e.waitUntil(boite.put(u.pathname, n.clone()).catch(() => {}));
			return n;
		}
		try {
			const n = await fetch(r, { cache: 'no-cache' });
			if (n.ok) e.waitUntil(boite.put(u.pathname, n.clone()).catch(() => {}));
			return n;
		} catch (x) {
			const la = await boite.match(u.pathname);
			if (la) return la;
			throw x;
		}
	})());
});

self.addEventListener('message', (e) => {
	// la page dit de quoi elle a besoin : les morceaux d'une ancienne version s'en vont
	const garde = new Set(e.data?.garde ?? []);
	if (!garde.size) return;
	e.waitUntil((async () => {
		const boite = await caches.open(BOITE);
		for (const r of await boite.keys()) {
			const p = new URL(r.url).pathname;
			if (GROS.test(p) && !garde.has(p.split('/').pop())) await boite.delete(r);
		}
	})());
});
