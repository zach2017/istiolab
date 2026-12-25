#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k -n istio-system port-forward svc/tracing 16686:80
