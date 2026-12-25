#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k apply --server-side -f vendor/kiali.yaml
k -n istio-system rollout status deployment/kiali --timeout=300s
