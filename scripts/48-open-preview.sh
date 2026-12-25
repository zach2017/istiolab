#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k -n demo port-forward svc/market-green 8081:80
