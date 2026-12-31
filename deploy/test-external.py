"""Ensayo MongoDB 7 aislado. Requiere PyYAML, OpenSSL y las imágenes ape10-local."""
import json
import os
import secrets
import shutil
import subprocess
import tempfile
import time
import urllib.request
from pathlib import Path
import yaml

root = Path(__file__).resolve().parents[1]
project = "ext" + secrets.token_hex(6)
password = secrets.token_hex(32)
tmp = tempfile.TemporaryDirectory()
folder = Path(tmp.name)
openssl = shutil.which("openssl") or "C:/Program Files/Git/usr/bin/openssl.exe"
subprocess.run([openssl,"req","-x509","-newkey","rsa:2048","-nodes","-days","1","-subj","/CN=mongo",
                "-addext","subjectAltName=DNS:mongo,DNS:localhost,IP:127.0.0.1",
                "-keyout","key","-out","ca.pem"],cwd=folder,check=True,capture_output=True)
(folder/"server.pem").write_bytes((folder/"key").read_bytes()+(folder/"ca.pem").read_bytes())
(folder/"key").unlink()
(folder/"server.pem").chmod(0o644)
db = yaml.safe_load((root/"deploy/mongo-host.yml").read_text())["services"]["mongo"]
db.pop("ports")
db.update(image="mongo:7", volumes=[str(folder)+":/tls:ro","store:/data/db"],tmpfs=["/data/configdb"])
data = dict(services={"mongo":db},volumes={"store":{}},networks={"default":{"internal":True}})
env = dict(os.environ, REGISTRY="local", IMAGE_TAG="ape10-local", PLATFORM="linux/amd64",
           PUBLIC_ORIGIN="http://localhost", MONGO_HOST="mongo", MONGO_PASSWORD=password,
           INTERNAL_API_KEY=secrets.token_hex(), JWT_SECRET=secrets.token_hex())
app = yaml.safe_load((root/"docker-compose.prod.mongodb.yml").read_text())
app = {k:v for k,v in app.items() if k in ("networks","services","volumes")}
app["networks"]["outbound"] = {"external":True,"name":project+"db_default"}
services = app["services"]
for name, spec in services.items():
    spec["image"] = "skydish-"+name+":ape10-local"
    if name in ("order","restaurant","payment","auth"):
        spec["volumes"][0]["source"] = str(folder/"ca.pem")
services["web"]["ports"] = ["127.0.0.1::8080"]
services["seed"] = dict(image="skydish-seed:ape10-local",networks=["outbound"],
                        volumes=[services["auth"]["volumes"][0]],
                        environment=dict(MONGO_URI=services["auth"]["environment"]["MONGO_URI"],
                                         SEED_PASSWORD=secrets.token_hex()))


def run(config, *args, quiet=False):
    name = project + ("db" if config is data else "app")
    return subprocess.run(["docker","compose","-p",name,"-f","-",*args],env=env,
                          cwd=root,input=json.dumps(config),text=True,check=True,capture_output=quiet).stdout


def api(path, obj=None, token=None, method=None):
    headers = {"Content-Type":"application/json"}
    if token:
        headers["Authorization"] = "Bearer "+token
    req = urllib.request.Request(base+path,json.dumps(obj).encode() if obj else None,headers,method=method)
    with urllib.request.urlopen(req,timeout=15) as response:
        print(path.split("/")[:3],response.status)
        return json.load(response)


def socket(payload=None):
    req = urllib.request.Request(url,payload.encode() if payload else None,{"Content-Type":"text/plain"})
    with urllib.request.urlopen(req,timeout=10) as response:
        return response.read().decode()


def start():
    run(app,"up","-d","--wait","--wait-timeout","150","web")
    return "http://"+run(app,"port","web","8080",quiet=True).strip()


try:
    run(data,"up","-d")
    shell = ["mongosh","--quiet","--host","127.0.0.1","--tls","--tlsCAFile","/tls/ca.pem"]
    for attempt in range(30):
        try:
            run(data,"exec","-T","mongo",*shell,"--eval","db.runCommand({ping:1})",quiet=True)
            break
        except subprocess.CalledProcessError:
            time.sleep(1)
    shutil.copy(root/"deploy/init-mongo.js",folder/"init.js")
    env.update(BOOT_APP=password,BOOT_ADMIN=secrets.token_hex(32))
    run(data,"exec","-T","-e","BOOT_APP","-e","BOOT_ADMIN","mongo",*shell,"--file","/tls/init.js")
    run(data,"exec","-T","mongo",*shell,"--eval",
        "try {db.getSiblingDB('skydish').runCommand({listCollections:1});quit(1)} catch(e){if(e.code!==13) throw e}")
    print("Mongo TLS: lectura anónima rechazada")
    run(app,"run","--rm","-T","seed",quiet=True)
    base = start()
    account = dict(email=project+"@example.invalid",password=secrets.token_hex())
    api("/auth/api/auth/registro",dict(account,nombre="Ensayo"))
    token = api("/auth/api/auth/login",account)["token"]
    local = next(x for x in api("/restaurant/api/locales") if x["abierto"])
    item = next(x for x in api("/restaurant/api/locales/"+local["_id"]+"/platos") if x["disponible"])
    path = "/order/api/pedidos"
    order = api(path,dict(items=[dict(platoId=item["_id"],cantidad=1)],metodoPago="caja"),token)
    url = base+"/order/socket.io/?EIO=4&transport=polling"
    url += "&sid="+json.loads(socket()[1:])["sid"]
    socket("40"+json.dumps({"token":token}))
    if not socket().startswith("40"):
        raise RuntimeError("Socket.IO auth")
    socket('42'+json.dumps(["suscribir",order["_id"]]))
    time.sleep(1)
    api(path+"/"+order["_id"]+"/cancelar",{},token,"PATCH")
    event = socket()
    if "pedido:actualizado" not in event or "cancelado" not in event:
        raise RuntimeError("Socket.IO evento")
    print("Socket.IO autenticado, evento de cancelación recibido")
    run(app,"down")
    run(data,"up","-d","--force-recreate")
    base = start()
    saved = api(path+"/"+order["_id"],token=token)
    if saved["_id"] != order["_id"] or saved["total"] != item["precio"] or saved["estado"]!="cancelado":
        raise RuntimeError("Persistencia")
    print("OK persistencia tras recrear MongoDB y aplicación")
finally:
    run(app,"down","-v")
    run(data,"down","-v")
    tmp.cleanup()
