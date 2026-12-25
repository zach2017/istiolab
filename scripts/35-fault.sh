#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k apply -f manifests/fault.yaml
client 'import urllib.request as u,urllib.error,sys,time
for i in range(30):
    try:
        req=u.Request(sys.argv[1]+"/api/items",headers={"Host":"drill.test"})
        assert u.urlopen(req,timeout=5).status==200
        req.add_header("X-Lab-Fault","yes")
        u.urlopen(req,timeout=5).close()
    except urllib.error.HTTPError as e:
        if e.code==503 and "fault filter abort" in e.read().decode():
            print("Expected Envoy fault observed"); break
        raise
    time.sleep(1)
else: raise RuntimeError("Did not see fault")' "$edge"
