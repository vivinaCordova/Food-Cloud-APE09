"""Ensayo desechable APE 9. Requiere imágenes ape10-local, Docker Compose y Python 3."""
import json
import secrets
import subprocess
import time
import urllib.request
from pathlib import Path

root = Path(__file__).resolve().parents[1]
project = "ape10test" + secrets.token_hex(6)
env = dict(MONGO_URI="mongodb://mongo:27017/skydish", JWT_SECRET=secrets.token_hex(),
           INTERNAL_API_KEY=secrets.token_hex(), CORS_ORIGIN="http://localhost")
services = {
    "mongo": dict(image="mongo:7", tmpfs=["/data/db", "/data/configdb"]),
    "seed": dict(build="./scripts", environment=dict(MONGO_URI=env["MONGO_URI"],
                                                     SEED_PASSWORD=secrets.token_hex())),
    "gateway": dict(environment={}),
    "web": dict(ports=["127.0.0.1::8080"],
                volumes=["./deploy/web.conf:/etc/nginx/conf.d/default.conf:ro"])
}
for name, port in dict(auth=5001, restaurant=5002, order=5005, payment=5004).items():
    services[name] = dict(environment=dict(env, PORT=str(port)))
    services["gateway"]["environment"][name.upper()+"_HOST"] = f"{name}:{port}"
services["order"]["environment"]["RESTAURANT_URL"] = "http://restaurant:5002"
services["payment"]["environment"]["ORDER_URL"] = "http://order:5005"
for name in set(services) - {"mongo", "seed"}:
    services[name]["image"] = "skydish-" + name + ":ape10-local"
services["seed"]["image"] = "skydish-seed:ape10-local"
services["web"]["networks"] = ["default", "edge"]
config = json.dumps(dict(services=services, networks={"default": {"internal": True}, "edge": {}}))


def compose(*args, capture=False):
    return subprocess.run(["docker", "compose", "-p", project, "-f", "-", *args],
                          input=config, text=True, cwd=root, check=True, capture_output=capture).stdout


def api(path, data=None, token=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    request = urllib.request.Request(base+path, json.dumps(data).encode() if data else None, headers)
    with urllib.request.urlopen(request, timeout=10) as response:
        print(path.split("/")[:3], response.status)
        return json.load(response)


try:
    compose("build", "seed")
    compose("up", "-d", "mongo")
    compose("run", "--rm", "-T", "seed", capture=True)
    compose("up", "-d", "--wait", "auth", "order", "restaurant", "payment", "gateway", "web")
    base = "http://" + compose("port", "web", "8080", capture=True).strip()
    time.sleep(2)
    account = dict(email=project+"@example.invalid", password=secrets.token_hex())
    api("/auth/api/auth/registro", dict(account, nombre="Ensayo"))
    token = api("/auth/api/auth/login", account)["token"]
    local = next(x for x in api("/restaurant/api/locales") if x["abierto"])
    item = next(x for x in api("/restaurant/api/locales/"+local["_id"]+"/platos") if x["disponible"])
    path = "/order/api/pedidos"
    order = api(path, dict(items=[dict(platoId=item["_id"], cantidad=1)], metodoPago="caja"), token)
    compose("restart", "order")
    compose("up", "-d", "--wait", "order")
    saved = api(path+"/"+order["_id"], token=token)
    if saved["_id"] != order["_id"] or saved["total"] != item["precio"]:
        raise RuntimeError("Pedido o precio incorrecto")
    print("Pedido recuperado tras reiniciar order. Solo MongoDB de ensayo.")
finally:
    compose("down")
