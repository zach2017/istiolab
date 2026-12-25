#!/usr/bin/env bash
source "$(dirname "$0")/workers.sh"
require_blue
scripts/37-label.sh
scripts/38-affinity.sh
trap 'scripts/42-start-worker.sh || { echo "Run scripts/42-start-worker.sh again"; exit 1; }' EXIT
trap 'exit 130' INT TERM
scripts/40-stop-worker.sh
scripts/41-test-worker.sh
