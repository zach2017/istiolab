#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k -n istio-ingress logs -l istio=ingressgateway -c istio-proxy --prefix --tail=25
for app in market school garden api market-green; do
  if [[ "$app" == market-green ]] && ! k -n demo get deployment market-green >/dev/null 2>&1; then continue; fi
  for container in app istio-proxy; do
    k -n demo logs -l app="$app" -c "$container" --prefix --tail=8
  done
done
