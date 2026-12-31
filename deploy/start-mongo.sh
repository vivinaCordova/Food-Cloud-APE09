#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

: "${PRIVATE_IP:?}" "${MONGO_IMAGE:?}"

[[ $MONGO_IMAGE =~ ^mongo:7([.][0-9]+)*$ ]]

[[ -s secrets/server.pem && -s secrets/ca.pem ]]

python3 - "$PRIVATE_IP" <<'PY'
import ipaddress, sys

ip = ipaddress.IPv4Address(sys.argv[1])

if not any(ip in ipaddress.ip_network(n) for n in (
    '10.0.0.0/8',
    '172.16.0.0/12',
    '192.168.0.0/16'
)):
    sys.exit('Direccion fuera de los rangos privados')
PY

ip -4 -o addr show | awk '{print $4}' | cut -d/ -f1 | grep -Fxq "$PRIVATE_IP"

docker image inspect "$MONGO_IMAGE" --format '{{.Id}} {{.Architecture}}'

docker compose -f mongo-host.yml config -q
docker compose -f mongo-host.yml up -d --pull never
docker compose -f mongo-host.yml ps