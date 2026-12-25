#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
install_chart istio-base vendor/base-1.32.2.tgz -n istio-system --create-namespace --set defaultRevision=default
