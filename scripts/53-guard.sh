#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
[[ $(market_host) == market-green.demo.svc.cluster.local ]] || { echo "Green must be live"; exit 1; }
for ((i=0;i<${1:-12};i++)); do
  if ! scripts/52-live-check.sh; then
    echo "Live test failed. Switching to blue."
    scripts/54-blue.sh
    exit 1
  fi
  sleep 3
done
