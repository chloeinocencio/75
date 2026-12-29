/* Offline shell for 75. Bump CACHE on every deploy so clients pick up new files. */
"use strict";

const CACHE = "75-v5";
const SHELL = [
  "./", "./index.html", "./app.css", "./app.js",
  "./manifest.webmanifest",
  "./icon-192.png", "./icon-512.png", "./icon-maskable-512.png", "./apple-touch-icon.png"
];

self.addEventListener("install", (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(SHELL)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (e) => {
  e.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener("fetch", (e) => {
  const req = e.request;
  if (req.method !== "GET" || new URL(req.url).origin !== self.location.origin) return;

  // Navigations go to the network first so a deploy is picked up straight away, and fall
  // back to the cached shell when offline.
  if (req.mode === "navigate") {
    // The privacy and support pages are separate documents. Caching them as the shell would
    // make the app open to the privacy policy next time it's offline.
    const page = new URL(req.url).pathname;
    if (page.endsWith(".html") && !page.endsWith("/index.html")) return;
    e.respondWith(
      fetch(req)
        .then((res) => {
          // Never keep an error page as the offline app.
          if (res.ok) {
            const copy = res.clone();
            caches.open(CACHE).then((c) => c.put("./index.html", copy));
          }
          return res;
        })
        .catch(() => caches.match("./index.html"))
    );
    return;
  }

  // Assets: serve from cache immediately, refresh in the background.
  e.respondWith(
    caches.match(req).then((hit) => {
      const net = fetch(req)
        .then((res) => {
          if (res && res.status === 200) {
            const copy = res.clone();
            caches.open(CACHE).then((c) => c.put(req, copy));
          }
          return res;
        })
        .catch(() => hit);
      return hit || net;
    })
  );
});
