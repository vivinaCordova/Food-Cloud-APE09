#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
[[ $TARGET == mongodb ]] || die "Se requiere TARGET=mongodb"
settings
validate_mongo
compose run --rm -T --no-deps --pull never auth node -e '
const m = require("mongoose");
m.connect(process.env.MONGO_URI,{serverSelectionTimeoutMS:8000}).then(async () => {
  const db = m.connection.db;
  const status = await db.command({connectionStatus:1});
  if (!m.connection.client.options.tls || db.databaseName!=="skydish" ||
      !status.authInfo.authenticatedUsers.some(u=>u.user==="skydish" && u.db==="skydish")) {
    throw Object.assign(Error(),{code:"SESSION"});
  }
  // El modelo Local de Mongoose usa la colección locals.
  const counts = {};
  for (const name of ["locals","platos","usuarios","pedidos"]) {
    counts[name] = await db.collection(name).countDocuments();
  }
  console.log("MongoDB: TLS, autenticación y lectura correctos", counts);
}).catch(e=>{
  const reason = {
    18:"Autenticación rechazada. Revisar usuario, authSource y variable MONGO_PASSWORD.",
    13:"Usuario sin permiso de lectura.",
    SESSION:"Verificar TLS, base y usuario autenticado."
  }[e.code];
  console.error(reason || "Revisar DNS privado, puerto, certificado y CA. Error: "+e.name);
  process.exitCode=1;
})
.finally(()=>m.disconnect());'
