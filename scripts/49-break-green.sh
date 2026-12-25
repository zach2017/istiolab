#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k -n demo rollout status deployment/market-green --timeout=90s
pods=$(k -n demo get pods -l app=market-green -o name)
[[ -n "$pods" ]]
for pod in $pods; do
  k -n demo exec "$pod" -c app -- touch /tmp/bad-sale
done
echo "Green returns 503 on Market pages. Health checks stay green."
