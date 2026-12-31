#!/usr/bin/env bash
# Ejecutar en App desde ~/ape10. No muestra variables ni documentos.
set -euo pipefail
dc() {
  sudo -n docker compose --env-file .env.mongodb -f docker-compose.prod.mongodb.yml "$@"
}
dc ps --format '{{.Service}} {{.Health}}'
[[ $(dc ps --format '{{.Health}}' | grep -c '^healthy$') == 6 ]]
for service in auth restaurant order payment; do
  curl -fsS --max-time 10 "http://127.0.0.1:3000/$service/health" | grep -qx ok
  echo "$service HTTP OK"
  dc exec -T "$service" node <<'JS'
const m=require("mongoose")
m.connect(process.env.MONGO_URI,{serverSelectionTimeoutMS:8000}).then(async()=>{
  const db=m.connection.db
  const session=await db.command({connectionStatus:1})
  if(!m.connection.client.options.tls || !session.authInfo.authenticatedUsers.length) throw Error()
  const counts={}
  for (const name of ["locals","platos","usuarios","pedidos"])
    counts[name]=await db.collection(name).countDocuments()
  console.log("TLS y sesión comprobados",counts)
  if(counts.locals<3 || counts.platos<15 || counts.usuarios<5) process.exitCode=1
}).catch(e=>{console.error("Fallo de verificación",e.name,e.code);process.exitCode=1}).finally(()=>m.disconnect())
JS
done
python3 - <<'PY'
import json, urllib.request
base='http://127.0.0.1:3000/restaurant'
def get(path):
    with urllib.request.urlopen(base+path,timeout=10) as response:
        return json.load(response)
places=get('/api/locales')
items=[dish for place in places for dish in get('/api/locales/'+place['_id']+'/platos')]
print('Catálogo HTTP',len(places),'locales',len(items),'platos')
if len(places)<3 or len(items)<15:
    raise SystemExit(1)
PY
dc exec -T restaurant node -e 'const n=require("fs").readdirSync("uploads").filter(f=>/\.(jpg|png)$/i.test(f)).length;console.log("Archivos de imagen",n);if(n<38)process.exitCode=1' </dev/null
