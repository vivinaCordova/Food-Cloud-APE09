#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
: "${IMAGE_TAG:?Indique versión}"
PLATFORM=${PLATFORM:-linux/amd64}
[[ $PLATFORM == linux/amd64 || $PLATFORM == linux/arm64 ]] || die "Plataforma inválida"
if [[ $TARGET == mongodb ]]; then services+=(seed); fi
for s in "${services[@]}"; do
  case "$s" in
    seed) args=(scripts) ;;
    gateway) args=(gateway) ;;
    web) args=(--build-arg REACT_APP_API_URL=same-origin frontend) ;;
    *) args=(-f "backend/$s-service/Dockerfile" backend) ;;
  esac
  ref="skydish-$s:$IMAGE_TAG"
  docker build --platform "$PLATFORM" -t "$ref" "${args[@]}"
  docker image inspect "$ref" --format '{{.RepoTags}} {{.Os}}/{{.Architecture}} {{.Size}} bytes {{.Id}}'
done
