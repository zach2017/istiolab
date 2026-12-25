#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
east=istio-lab-worker
west=istio-lab-worker2
# The outage is restricted to one verified Docker container in this kind lab.
verify_worker() {
  local labels
  labels=$(docker inspect -f '{{index .Config.Labels "io.x-k8s.kind.cluster"}}/{{index .Config.Labels "io.x-k8s.kind.role"}}' "$east")
  [[ "$labels" == istio-lab/worker ]] || { echo "Unexpected worker identity"; return 1; }
  k get node "$east" >/dev/null
}
check_placement() {
  local ns selector node
  ns=$1
  selector=$2
  k -n "$ns" wait --timeout=90s --for=condition=Ready pod -l "$selector"
  for node in "$east" "$west"; do
    k -n "$ns" get pods -l "$selector" --field-selector="spec.nodeName=$node,status.phase=Running" -o name | grep '^pod/'
  done
}
