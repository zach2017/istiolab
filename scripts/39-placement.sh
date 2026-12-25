#!/usr/bin/env bash
source "$(dirname "$0")/workers.sh"
k get nodes -L lab.example/wing
k get pods -A -o wide
for app in api market school garden; do check_placement demo "app=$app"; done
check_placement istio-ingress istio=ingressgateway
check_placement istio-system app=istiod
k -n demo get pods -l app=client --field-selector="spec.nodeName=$west,status.phase=Running" -o name | grep '^pod/'
# CoreDNS may also run on the control plane.
k -n kube-system get pods -l k8s-app=kube-dns --field-selector="spec.nodeName!=$east,status.phase=Running" -o name | grep '^pod/' || {
  echo "No DNS pod outside east. Check CoreDNS placement first."; exit 1; }
