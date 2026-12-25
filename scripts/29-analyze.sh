#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
rc=0
istioctl analyze --context "$ctx" -A || rc=$?
istioctl proxy-status --context "$ctx"
exit "$rc"
