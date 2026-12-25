#!/usr/bin/env bash
source "$(dirname "$0")/workers.sh"
for wing in east west; do
  k get nodes -l "lab.example/wing=$wing" -o name | grep '^node/'
done
install_chart istiod vendor/istiod-1.32.2.tgz -n istio-system -f values/istiod.yaml -f values/split-istiod.yaml
install_chart istio-ingressgateway vendor/gateway-1.32.2.tgz -n istio-ingress -f values/gateway.yaml -f values/split-gateway.yaml
install_chart stores chart -n demo --set splitWorkers=true
k -n demo patch deployment client --type merge -p '{"spec":{"template":{"spec":{"nodeSelector":{"lab.example/wing":"west"}}}}}'
k -n demo rollout status deployment/client --timeout=180s
k -n istio-system rollout status deployment/istiod --timeout=240s
k -n istio-ingress rollout status deployment/istio-ingressgateway --timeout=240s
for app in api market school garden; do
  k -n demo rollout status deployment/"$app" --timeout=240s
done
scripts/39-placement.sh
