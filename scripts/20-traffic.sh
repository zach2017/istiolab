#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
client 'import sys,urllib.request as u,time
errors=0
for i in range(int(sys.argv[2])):
    try: print(u.urlopen(sys.argv[1]+"/"+("market","school","garden")[i%3]+"/data",timeout=6).read().decode().strip(),flush=True)
    except OSError as e: print(e,flush=True); errors+=1
    time.sleep(.5)
sys.exit(bool(errors))' "$edge" "${1:-120}"
