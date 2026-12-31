#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
settings
date -u
uptime
free -h
df -h /
top -b -n 1 | head -n 10 || true
cat /proc/net/dev
compose ps
docker stats --no-stream
docker system df
docker images
command -v aws >/dev/null || die "CloudWatch pendiente, falta AWS CLI"
specs=()
add_ec2() {
  for m in CPUUtilization NetworkIn NetworkOut StatusCheckFailed; do specs+=("EC2:InstanceId:$1:$m"); done
}
add_ec2 "$EC2_ID"
if [[ $TARGET == mongodb ]]; then
  add_ec2 "$MONGO_EC2_ID"
else
  for m in CPUUtilization DatabaseConnections FreeStorageSpace; do specs+=("RDS:DBInstanceIdentifier:$RDS_ID:$m"); done
fi
for spec in "${specs[@]}"; do
  IFS=: read -r ns dim id metric <<< "$spec"
  [[ -n $id ]] || die "Falta $dim"
  echo "$ns $id $metric"
  aws cloudwatch get-metric-statistics --region "$AWS_REGION" --namespace "AWS/$ns" --metric-name "$metric" --dimensions Name="$dim",Value="$id" --start-time "$(date -u -d '30 minutes ago' +%FT%TZ)" --end-time "$(date -u +%FT%TZ)" --period 300 --statistics Average Sum --no-cli-pager
done
