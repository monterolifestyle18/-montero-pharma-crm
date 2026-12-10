const C="montero-crm-v5";;
self.addEventListener("install",e=>e.waitUntil(caches.open(C).then(c=>c.addAll(["./","./index.html","./manifest.webmanifest"])).then(()=>self.skipWaiting())));
self.addEventListener("activate",e=>e.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k!==C).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener("fetch",e=>{
 if(e.request.method!=="GET"||new URL(e.request.url).origin!==location.origin)return;
 const isPage=e.request.mode==="navigate"||new URL(e.request.url).pathname.endsWith("/index.html")||new URL(e.request.url).pathname.endsWith("/");
 if(isPage){
  e.respondWith(fetch(e.request).then(response=>{const copy=response.clone();caches.open(C).then(c=>c.put(e.request,copy));return response}).catch(()=>caches.match(e.request).then(r=>r||caches.match("./index.html"))));
 }else{
  e.respondWith(caches.match(e.request).then(r=>r||fetch(e.request)));
 }
});