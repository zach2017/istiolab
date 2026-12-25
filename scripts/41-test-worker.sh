#!/usr/bin/env bash
source "$(dirname "$0")/workers.sh"
verify_worker
[[ $(docker inspect -f '{{.State.Running}}' "$east") == false ]]
k wait --for=condition=Ready=Unknown "node/$east" --timeout=100s || {
  [[ $(k get node "$east" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}') == False ]] || exit 1
}
k get nodes
k -n demo get pods -o wide
site=$(k -n demo get pods -l app=market --field-selector="spec.nodeName=$west,status.phase=Running" -o jsonpath='{.items[0].metadata.name}')
api=$(k -n demo get pods -l app=api --field-selector="spec.nodeName=$west,status.phase=Running" -o jsonpath='{.items[0].metadata.name}')
client 'import sys,urllib.request as u,json,time
url,site,api=sys.argv[1:]
deadline=time.monotonic()+90
good=0
while time.monotonic()<deadline:
    try:
        result=json.load(u.urlopen(url,timeout=5))
        print(result,flush=True)
        if result["sitePod"]==site and result["apiPod"]==api: good+=1
        else: good=0
        if good==5: break
    except (OSError,ValueError,KeyError) as e:
        print(e,flush=True)
        good=0
    time.sleep(1)
else: raise SystemExit("Could not confirm five calls on west")' "$edge/market/data" "$site" "$api"
scripts/13-smoke.sh
