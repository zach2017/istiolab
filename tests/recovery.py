"""Run the real shell decision logic with simulated cluster commands, never a real cluster."""
import os, subprocess as sp, tempfile
from pathlib import Path
with tempfile.TemporaryDirectory() as d:
    root=Path(d)
    mock=root/"kubectl"
    mock.write_text("""#!/usr/bin/env bash
set -eu
case "$*" in
 *"get virtualservice."*) cat "$STATE" ;;
 *"apply -f manifests/green.yaml"*) echo market-green.demo.svc.cluster.local > "$STATE"; echo green >> "$LOG";;
 *"apply -f manifests/routes.yaml"*) echo market.demo.svc.cluster.local > "$STATE"; echo blue >> "$LOG";;
 *"get pods -l app=market-green"*) echo pod/market-green-test ;;
 *"touch /tmp/bad-sale"*) touch "$BAD" ;;
 *"rm -f /tmp/bad-sale"*) rm -f "$BAD" ;;
 *"test -f /tmp/bad-sale"*) test -f "$BAD" ;;
 *"tests"*) exit 1 ;;
 *"Four checks passed"*)
    if [[ "$*" == *" green "* ]]; then test ! -f "$BAD"; fi
    if [[ "$*" == *" blue "* ]]; then grep -q '^market.demo' "$STATE"; fi ;;
 *"api/items"*) echo apiPod ;;
esac
""")
    mock.chmod(0o755)
    for cmd in ("helm","kind","docker"):
        (root/cmd).symlink_to(mock)
    env=dict(os.environ,PATH=d+os.pathsep+os.environ["PATH"],STATE=d+"/state",LOG=d+"/log",BAD=d+"/bad")
    def run(script,success=True):
        result=sp.run(["scripts/"+script+".sh"],env=env)
        assert (result.returncode==0)==success,script
    log=root/"log"
    run("54-blue")
    run("49-break-green")
    run("51-promote",False)
    assert log.read_text().split()==["blue"]
    run("50-repair-green")
    run("51-promote")
    run("49-break-green")
    run("53-guard",False)
    assert log.read_text().split()==["blue","green","blue"]
    run("57-rollback-demo")
    assert log.read_text().split()[-3:]==["blue","green","blue"]
    print("Simulated preflight, promotion, guard and rollback passed")
    # Run the actual wrapper against a temporary lab with stubbed drill steps.
    import shutil
    folder=root/"scripts"
    folder.mkdir()
    for name in ["43-worker-demo.sh","common.sh","workers.sh"]:
        shutil.copy2(Path("scripts")/name,folder/name)
    for name in ["37-label","38-affinity","40-stop-worker","41-test-worker","42-start-worker"]:
        step=folder/(name+".sh")
        step.write_text("#!/bin/bash\necho "+name+" >> \"$LOG\"\nexit "+("1" if name.startswith("41-") else "0")+"\n")
        step.chmod(0o755)
    assert sp.run([folder/"43-worker-demo.sh"],env=env).returncode!=0
    assert log.read_text().split()[-3:]==["40-stop-worker","41-test-worker","42-start-worker"]
    print("Worker recovery after a failed check passed")
