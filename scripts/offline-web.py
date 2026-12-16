from pathlib import Path
import hashlib,json
root=Path('build/web')
files=sorted(p for p in root.rglob('*') if p.is_file() and p.name not in ('vieday-sw.js','flutter_service_worker.js'))
digest=hashlib.sha256()
for p in files:
    digest.update(p.read_bytes())
urls=[p.relative_to(root).as_posix() for p in files]
(root/'vieday-sw.js').write_text('const CACHE="vieday-'+digest.hexdigest()[:16]+'";\nconst FILES='+json.dumps(urls)+';\n'+'''
self.addEventListener('install',e=>e.waitUntil(caches.open(CACHE).then(c=>c.addAll(FILES)).then(()=>self.skipWaiting())));
self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k.startsWith('vieday-')&&k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',e=>{
  if(e.request.method!=='GET'||new URL(e.request.url).origin!==self.location.origin)return;
  const url=new URL(e.request.url); url.search='';
  e.respondWith(caches.open(CACHE).then(async c=>{
    if(e.request.mode==='navigate'){return (await c.match('index.html'))||fetch(e.request);}
    return (await c.match(url.href))||fetch(e.request);
  }));
});
''')
