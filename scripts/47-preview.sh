#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k -n demo rollout status deployment/market-green --timeout=90s
visit http://market-green green 0
