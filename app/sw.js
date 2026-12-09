// Service worker : l'appli marche hors ligne (dernière version vue), et se met
// à jour dès qu'il y a du réseau (réseau d'abord, cache en secours).
// Le firmware (firmware/*.bin) n'est jamais mis en cache.
const CACHE = "pingpongbot-__VERSION__";
const COQUILLE = ["./", "index.html", "style.css", "app.js", "robot.js", "exercices.json", "manifest.webmanifest",
  "icone.svg", "icone-180.png", "icone-192.png"];

self.addEventListener("install", (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(COQUILLE)).catch(() => {}).then(() => self.skipWaiting()));
});
self.addEventListener("activate", (e) => {
  e.waitUntil(caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
    .then(() => self.clients.claim()));
});
self.addEventListener("fetch", (e) => {
  const u = new URL(e.request.url);
  if (e.request.method !== "GET" || u.origin !== location.origin || u.pathname.includes("/firmware/")) return;
  e.respondWith(fetch(e.request).then((r) => {
    if (r.ok) { const copie = r.clone(); caches.open(CACHE).then((c) => c.put(e.request, copie)); }
    return r;
  }).catch(() => caches.match(e.request, { ignoreSearch: true }).then((r) => r || caches.match("index.html"))));
});
