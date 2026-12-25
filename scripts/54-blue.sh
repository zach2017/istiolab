#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k apply -f manifests/routes.yaml
require_blue
visit "$edge" blue 45
echo "Blue is serving Market."
