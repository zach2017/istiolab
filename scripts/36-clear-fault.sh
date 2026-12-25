#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k delete -f manifests/fault.yaml --ignore-not-found
