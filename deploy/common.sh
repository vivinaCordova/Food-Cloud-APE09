#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
services=(auth restaurant order payment gateway web)
export TARGET=${TARGET:-postgres}
case "$TARGET" in
  postgres) envfile=.env.production; manifest=docker-compose.prod.yml; project=skydish-prod ;;
  mongodb) envfile=.env.mongodb; manifest=docker-compose.prod.mongodb.yml; project=skydish-mongodb ;;
  *) echo "TARGET desconocido" >&2; exit 1 ;;
esac
release=".release/$TARGET"
compose() { docker compose -p "$project" --env-file "$envfile" -f "$manifest" "$@"; }
die() { echo "$*" >&2; exit 1; }
settings() {
  [[ -f $envfile ]] || die "Falta $envfile"
  while IFS='=' read -r key value || [[ -n $key ]]; do
    case "$key" in
      AWS_REGION|REGISTRY|IMAGE_TAG|PLATFORM|PUBLIC_ORIGIN|MONGO_EC2_ID|MONGO_HOST|RDS_ID|EC2_ID|PGHOST|PGPORT|PGUSER|PGDATABASE)
        export "$key=${value%$'\r'}" ;;
    esac
  done < "$envfile"
}
registry() {
  [[ $AWS_REGION =~ ^[a-z0-9-]+$ && $REGISTRY =~ ^[0-9]{12}\.dkr\.ecr\.([a-z0-9-]+)\.amazonaws\.com$ && ${BASH_REMATCH[1]} == "$AWS_REGION" ]] || die "Registro ECR o región inválidos"
  aws ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "$REGISTRY"
}
require_postgres() {
  [[ -f deploy/migrate.sh && -f backend/common/postgres.js ]] || die "Bloqueado: falta implementar y validar el adaptador PostgreSQL y la migración."
}

validate_mongo() {
  [[ -s secrets/mongo-ca.pem && $(stat -c %a "$envfile") == 600 ]] || die "Revisar CA y permisos 600"
  [[ -z ${MONGO_PASSWORD+x} ]] || die "No exportar MONGO_PASSWORD"
  [[ $(grep -c '^MONGO_PASSWORD=' "$envfile") == 1 ]] || die "Definir MONGO_PASSWORD una sola vez. MONGO_PASS no se utiliza."
  grep -Eq '^MONGO_PASSWORD=[a-f0-9]{64}$' "$envfile" || die "Formato distinto al de la plantilla. Verificar la configuración existente sin regenerar la contraseña."
  python3 - "$MONGO_HOST" <<'PY'
import ipaddress, socket, sys
nets = list(map(ipaddress.ip_network, ['10.0.0.0/8','172.16.0.0/12','192.168.0.0/16']))
addresses = socket.getaddrinfo(sys.argv[1],27017, type=socket.SOCK_STREAM)
if not addresses or not all(any(ipaddress.ip_address(a[4][0]) in n for n in nets) for a in addresses):
    sys.exit("Se requiere DNS privado de VPC")
PY
}
