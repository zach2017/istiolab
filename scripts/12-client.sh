#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k apply -f manifests/client.yaml
k -n demo rollout status deployment/client --timeout=180s
