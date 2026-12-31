#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
[[ -s $release/previous ]] || die "No existe una versión anterior validada"
ROLLBACK=1 bash deploy/deploy.sh "$(cat $release/previous)"
