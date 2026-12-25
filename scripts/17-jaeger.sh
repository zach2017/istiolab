#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k apply --server-side -f vendor/jaeger.yaml
k -n istio-system rollout status deployment/jaeger --timeout=300s
