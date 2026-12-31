#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
compose ps
if [[ $TARGET == mongodb ]]; then bash deploy/check-mongo.sh; fi
base=${1:-http://127.0.0.1:3000}
for route in /index.html /auth/health /restaurant/health /payment/health /order/health /restaurant/api/locales '/order/socket.io/?EIO=4&transport=polling'; do
  body=$(curl -fsS --max-time 10 "$base$route")
  case "$route" in
    /index.html) [[ $body == *'id="root"'* ]] ;;
    */health) [[ $body == ok ]] ;;
    */locales) [[ $body == '['* ]] ;;
    *) [[ $body == '0{'* ]] ;;
  esac || die "Respuesta inesperada en $route"
  echo "OK $route"
done
