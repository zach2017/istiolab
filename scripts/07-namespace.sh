#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k create namespace demo --dry-run=client -o yaml | k apply -f -
k label namespace demo istio-injection=enabled --overwrite
