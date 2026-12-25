#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
tag=${1:-mesh-demo:green-v2}
docker build --build-arg EDITION=green -t "$tag" app
kind load docker-image "$tag" --name istio-lab
