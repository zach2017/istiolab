#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k -n istio-ingress port-forward svc/istio-ingressgateway 8080:80
