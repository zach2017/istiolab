#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
require_blue
visit "$edge" blue 20
scripts/47-preview.sh
# Set recovery before attempting the write, including a lost kubectl response.
recover() {
  echo "Promotion did not finish. Returning traffic to blue." >&2
  scripts/54-blue.sh || echo "Recovery unconfirmed. Run scripts/54-blue.sh and inspect endpoints." >&2
  exit 1
}
trap recover EXIT
trap 'exit 130' INT TERM
k apply -f manifests/green.yaml
visit "$edge" green 40
if [[ ${1:-} == simulate-failure ]]; then scripts/49-break-green.sh; fi
scripts/52-live-check.sh
trap - EXIT INT TERM
echo "Green is live. Blue remains available."
