#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k apply --server-side -f vendor/grafana.yaml
k -n istio-system rollout status deployment/grafana --timeout=300s
