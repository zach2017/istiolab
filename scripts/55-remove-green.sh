#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
require_blue
visit "$edge" blue 30
helm uninstall preview -n demo --kube-context "$ctx" --ignore-not-found --wait
