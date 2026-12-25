#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k -n demo get endpointslices -l kubernetes.io/service-name=api -w -o yaml
