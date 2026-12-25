#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
docker build -t mesh-demo:blue-v1 app
