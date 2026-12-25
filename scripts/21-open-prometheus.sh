#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k -n istio-system port-forward svc/prometheus 9090:9090
