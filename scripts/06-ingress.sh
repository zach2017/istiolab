#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
install_chart istio-ingressgateway vendor/gateway-1.32.2.tgz -n istio-ingress --create-namespace -f values/gateway.yaml
