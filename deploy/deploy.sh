#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
settings
if [[ $TARGET == postgres ]]; then require_postgres; else validate_mongo; fi
case "$(uname -m)" in
  x86_64) expected=linux/amd64 ;;
  aarch64) expected=linux/arm64 ;;
  *) die "CPU no admitida" ;;
esac
[[ $PLATFORM == "$expected" ]] || die "Imagen incompatible con EC2"
[[ $PUBLIC_ORIGIN == https://* && ( $TARGET == mongodb || ${PGHOST:-} == *.rds.amazonaws.com ) ]] || die "Revisar origen HTTPS y DNS de RDS"
if [[ $# == 1 ]]; then
  export IMAGE_TAG="$1"
  export ROLLBACK=1
fi
if [[ $TARGET == mongodb ]]; then
  [[ $IMAGE_TAG =~ ^mongo7-[a-f0-9]{12}$ ]] || die "Etiqueta MongoDB requerida"
fi
compose config -q
registry
compose pull
if [[ $TARGET == mongodb ]]; then bash deploy/check-mongo.sh
elif [[ ${ROLLBACK:-0} != 1 ]]; then bash deploy/migrate.sh; fi
compose up -d --wait --wait-timeout 180
bash deploy/healthcheck.sh
mkdir -p "$release"
if [[ -s $release/current && $(cat $release/current) != "$IMAGE_TAG" ]]; then
  cp $release/current $release/previous
fi
echo "$IMAGE_TAG" > $release/current
