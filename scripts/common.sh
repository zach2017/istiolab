#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
ctx=kind-istio-lab
k() { kubectl --context "$ctx" "$@"; }
install_chart() { helm upgrade --install --kube-context "$ctx" --wait --timeout 6m "$@"; }
client() { k -n demo exec deployment/client -c client -- python -c "$@"; }
edge=http://istio-ingressgateway.istio-ingress.svc.cluster.local
probe() { client 'import sys,urllib.request as u
print(u.urlopen(sys.argv[1],timeout=6).read().decode().strip())' "$1"; }
api_pod() { k -n demo get pods -l app=api -o jsonpath='{.items[0].metadata.name}'; }
