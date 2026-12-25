#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k -n istio-ingress logs -l istio=ingressgateway -c istio-proxy --prefix --tail=25
for app in market school garden api; do
  for container in app istio-proxy; do
    k -n demo logs -l app="$app" -c "$container" --prefix --tail=8
  done
done
