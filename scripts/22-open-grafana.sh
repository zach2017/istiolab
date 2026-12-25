#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k -n istio-system port-forward svc/grafana 3000:3000
