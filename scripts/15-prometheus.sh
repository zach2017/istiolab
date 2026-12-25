#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k apply --server-side -f vendor/prometheus.yaml
k -n istio-system rollout status deployment/prometheus --timeout=300s
