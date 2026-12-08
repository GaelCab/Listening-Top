const CACHE='listening-top-v5';
self.addEventListener('install',e=>e.waitUntil(caches.open(CACHE).then(c=>c.addAll(['./','./index.html','./manifest.webmanifest','./icon.svg'])).then(()=>self.skipWaiting())));
self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',e=>{
 if(e.request.method!=='GET'||new URL(e.request.url).origin!==location.origin)return;
 const isPage=e.request.mode==='navigate'||new URL(e.request.url).pathname.endsWith('/index.html')||new URL(e.request.url).pathname.endsWith('/Listening-Top/');
 e.respondWith((async()=>{
  const cache=await caches.open(CACHE);
  if(isPage){
   try{
    const fresh=await fetch(e.request);
    if(fresh.ok)cache.put(e.request,fresh.clone());
    return fresh;
   }catch{return (await cache.match(e.request))||cache.match('./index.html')}
  }
  const cached=await cache.match(e.request);
  const fresh=fetch(e.request).then(r=>{
   if(r.ok)cache.put(e.request,r.clone());
   return r}).catch(()=>cached);
  return cached||fresh;
 })())});
