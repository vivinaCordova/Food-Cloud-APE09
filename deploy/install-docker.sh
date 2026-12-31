#!/usr/bin/env bash
set -euo pipefail
source /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 24.04 ]] || { echo "Solo Ubuntu 24.04, verificar AMI"; exit 1; }
if ! docker compose version; then
  sudo apt-get update
  sudo apt-get install -y docker.io docker-compose-v2
fi
if [[ ${ROLE:-app} == data ]]; then
  sudo systemctl enable --now docker
  sudo docker compose version
  exit 0
fi
sudo apt-get install -y curl ca-certificates nginx python3
if [[ ${TARGET:-postgres} == postgres ]]; then sudo apt-get install -y postgresql-client; fi
command -v aws >/dev/null || sudo snap install aws-cli --classic
sudo systemctl enable --now docker
sudo docker version
sudo docker compose version
