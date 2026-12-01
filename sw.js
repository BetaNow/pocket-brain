// Service worker minimal pour un hébergement statique (GitHub Pages…) qui ne permet pas
// d'envoyer d'en-têtes HTTP : il ajoute COOP/COEP aux réponses de ce site pour obtenir
// l'isolation cross-origin (crossOriginIsolated), nécessaire au multithread WASM en mode CPU.
// Les ressources externes utilisées (jsDelivr, Hugging Face, Google Fonts) envoient déjà
// les en-têtes CORS/CORP compatibles avec « require-corp ».
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", (e) => e.waitUntil(self.clients.claim()));
self.addEventListener("fetch", (e) => {
  const req = e.request;
  if (new URL(req.url).origin !== self.location.origin) return; // on ne touche qu'aux fichiers du site
  if (req.cache === "only-if-cached" && req.mode !== "same-origin") return;
  e.respondWith(
    fetch(req).then((res) => {
      if (res.status === 0) return res;
      const h = new Headers(res.headers);
      h.set("Cross-Origin-Opener-Policy", "same-origin");
      h.set("Cross-Origin-Embedder-Policy", "require-corp");
      return new Response(res.body, { status: res.status, statusText: res.statusText, headers: h });
    })
  );
});
