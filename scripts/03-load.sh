#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
kind load docker-image mesh-demo:blue-v1 --name istio-lab
