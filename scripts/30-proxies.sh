#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
for pair in istio-ingress:istio=ingressgateway demo:app=market; do
  ns=${pair%:*}
  pod=$(k -n "$ns" get pods -l "${pair#*:}" -o jsonpath='{.items[0].metadata.name}')
  echo "$ns / $pod"
  for part in listeners routes clusters endpoints; do
    istioctl proxy-config "$part" "$pod" -n "$ns" --context "$ctx"
  done
done
