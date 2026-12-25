#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
if ! kind get clusters | grep -Fxq istio-lab; then
  kind create cluster --name istio-lab --config manifests/kind.yaml --wait 180s
fi
k get nodes -o wide
