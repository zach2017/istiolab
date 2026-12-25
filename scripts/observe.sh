#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
for action in scripts/15-*.sh scripts/16-*.sh scripts/17-*.sh scripts/18-*.sh scripts/19-*.sh; do
  echo "Running $action"
  "$action"
done
