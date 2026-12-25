#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
tag=${1:-mesh-demo:green-v2}
scripts/45-build-green.sh "$tag"
scripts/46-deploy-green.sh "$tag"
scripts/51-promote.sh
