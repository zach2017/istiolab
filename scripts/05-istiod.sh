#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
install_chart istiod vendor/istiod-1.32.2.tgz -n istio-system -f values/istiod.yaml
