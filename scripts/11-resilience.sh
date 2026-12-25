#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k apply -f manifests/resilience.yaml
