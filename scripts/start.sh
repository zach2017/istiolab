#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
for action in scripts/00-*.sh scripts/01-*.sh scripts/02-*.sh scripts/03-*.sh scripts/04-*.sh scripts/05-*.sh scripts/06-*.sh scripts/07-*.sh scripts/08-*.sh scripts/09-*.sh scripts/10-*.sh scripts/11-*.sh scripts/12-*.sh scripts/13-*.sh; do
  echo "Running $action"
  "$action"
done
