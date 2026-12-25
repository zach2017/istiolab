#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
scripts/54-blue.sh
scripts/45-build-green.sh
scripts/46-deploy-green.sh
scripts/50-repair-green.sh
# Prove the cutover happened by checking for the marker set only after green passed.
if scripts/51-promote.sh simulate-failure; then
  echo "Unexpected success"; exit 1
fi
k -n demo exec deployment/market-green -c app -- test -f /tmp/bad-sale
require_blue
visit "$edge" blue 20
scripts/50-repair-green.sh
echo "Rollback verified. Blue is live and green is repaired."
