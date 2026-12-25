#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
for attempt in {1..20}; do
  if probe "$edge/api/items" 2>/dev/null | grep -q apiPod; then break; fi
  sleep 2
done
client 'import urllib.request as u,sys,json,urllib.error
edge=sys.argv[1]
for site in ("market","garden","school"):
    assert site in u.urlopen(edge+"/"+site+"/", timeout=6).read().decode()
    result=json.load(u.urlopen(edge+"/"+site+"/data",timeout=6))
    print(site,result)
    assert result["apiPod"].startswith("api-") and result["sitePod"].startswith(site+"-")
assert "apiPod" in json.load(u.urlopen(edge+"/api/items", timeout=6))
try: u.urlopen(edge+"/missing",timeout=6)
except urllib.error.HTTPError as e: assert e.code==404
else: raise RuntimeError("Expected 404")
print("Routes OK")' "$edge"
