#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k -n demo rollout status deployment/api --timeout=90s
pods=$(k -n demo get pods -l app=api -o jsonpath='{.items[*].metadata.name}')
set -- $pods
[[ $# == 2 ]] || { echo "Need exactly two API pods"; exit 1; }
victim=$1
survivor=$2
k -n demo wait --for=condition=Ready pod -l app=api --timeout=60s
restore() {
  k -n demo exec "$victim" -c app -- rm -f /tmp/unready
  k -n demo wait --for=condition=Ready "pod/$victim" --timeout=90s
}
trap restore EXIT
trap 'exit 130' INT TERM
echo "Removing $victim from ready endpoints"
k -n demo exec "$victim" -c app -- touch /tmp/unready
k -n demo wait --for=condition=Ready=false "pod/$victim" --timeout=60s
k -n demo get endpointslices -l kubernetes.io/service-name=api -o yaml
for attempt in {1..30}; do
  if probe "$edge/api/items" | grep -Fq "$survivor"; then break; fi
  sleep 1
done
sleep 3
client 'import json,sys,urllib.request as u
for path in ["/api/items","/market/data"]*5:
    pod=json.load(u.urlopen(sys.argv[1]+path,timeout=6))["apiPod"]
    print(path,pod)
    assert pod==sys.argv[2]' "$edge" "$survivor"
echo "Ten requests passed. Restoring $victim."
