"""Make the browser build's service worker fetch fresh files first (owner, 16 Dec 2026: a reload should
be enough to get a new build, not closing every tab). Godot's worker serves its cache first; this patch
makes it go to the network first (asking the server whether each file changed, so the browser's own
cache cannot serve a stale copy either), and use the cached copy only when offline. A new worker also
takes over at once (skipWaiting, clients.claim).

    python3 tools/patch_service_worker.py play/index.service.worker.js
"""
import sys

p = sys.argv[1]
s = open(p).read()


def rep(a, b):
    global s
    if s.count(a) != 1:
        sys.exit("service worker patch: expected once: " + a[:60])
    s = s.replace(a, b)


rep("event.waitUntil(caches.open(CACHE_NAME).then((cache) => cache.addAll(CACHED_FILES)));",
    "self.skipWaiting(); event.waitUntil(caches.open(CACHE_NAME).then((cache) => cache.addAll(CACHED_FILES)));")
rep("return ('navigationPreload' in self.registration)",
    "self.clients.claim(); return ('navigationPreload' in self.registration)")
rep("response = await self.fetch(event.request);",
    "response = await self.fetch(event.request, { cache: 'no-cache' });")
rep("""				let cached = await cache.match(event.request);
				if (cached != null) {
					if (ENSURE_CROSSORIGIN_ISOLATION_HEADERS) {
						cached = ensureCrossOriginIsolationHeaders(cached);
					}
					return cached;
				}
				// Try network if don't have it in cache.
				const response = await fetchAndCache(event, cache, isCacheable);
				return response;""",
    """				// Network first (a reload gets the newest build); the cache only when offline
				try {
					return await fetchAndCache(event, cache, isCacheable);
				} catch (e) {
					let cached = await cache.match(event.request);
					if (cached != null) {
						if (ENSURE_CROSSORIGIN_ISOLATION_HEADERS) {
							cached = ensureCrossOriginIsolationHeaders(cached);
						}
						return cached;
					}
					return caches.match(OFFLINE_URL);
				}""")
open(p, "w").write(s)
print("service worker patched: network first")
