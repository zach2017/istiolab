#!/usr/bin/env bash
source "$(dirname "$0")/workers.sh"
verify_worker
scripts/39-placement.sh
require_blue
scripts/13-smoke.sh
echo "Stopping only $east. Restore with scripts/42-start-worker.sh"
docker stop -t 5 "$east"
