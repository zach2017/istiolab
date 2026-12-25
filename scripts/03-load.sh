#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
kind load docker-image mesh-demo:1 --name istio-lab
