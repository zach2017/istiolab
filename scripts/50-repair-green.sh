#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
pods=$(k -n demo get pods -l app=market-green -o name)
[[ -n "$pods" ]]
for pod in $pods; do
  k -n demo exec "$pod" -c app -- rm -f /tmp/bad-sale
done
scripts/47-preview.sh
