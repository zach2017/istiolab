#!/usr/bin/env bash
source "$(dirname "$0")/workers.sh"
verify_worker
docker start "$east"
k wait --for=condition=Ready "node/$east" --timeout=240s
for app in market school garden api client; do k -n demo rollout status deployment/"$app" --timeout=240s; done
k -n istio-ingress rollout status deployment/istio-ingressgateway --timeout=240s
k -n istio-system rollout status deployment/istiod --timeout=240s
scripts/39-placement.sh
scripts/13-smoke.sh
