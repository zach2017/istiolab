#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
require_blue
visit "$edge" blue 20
install_chart preview chart -n demo -f values/green.yaml --set-string image="${1:-mesh-demo:green-v2}" --atomic
k -n demo rollout status deployment/market-green --timeout=180s
k -n demo get pods -l app=market-green -o wide
