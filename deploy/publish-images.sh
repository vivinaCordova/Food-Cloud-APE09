#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
if [[ $TARGET == postgres ]]; then
  require_postgres
else
  [[ ${IMAGE_TAG:-} =~ ^mongo7-[a-f0-9]{12}$ ]] || die "Usar mongo7-<12 hex>"
  [[ ${ECR_PUBLISH:-} == "$IMAGE_TAG" ]] || die "Confirme la etiqueta autorizada en ECR_PUBLISH"
  services+=(seed)
fi
: "${IMAGE_TAG:?}" "${PLATFORM:?}"
registry
for s in "${services[@]}"; do
  ref="skydish-$s:$IMAGE_TAG"
  [[ $(docker image inspect "$ref" --format '{{.Os}}/{{.Architecture}}') == "$PLATFORM" ]] || die "$ref incompatible"
  docker tag "$ref" "$REGISTRY/$ref"
  docker push "$REGISTRY/$ref"
  aws ecr describe-images --region "$AWS_REGION" --repository-name "skydish-$s" --image-ids imageTag="$IMAGE_TAG" --query 'imageDetails[].imageDigest'
done
