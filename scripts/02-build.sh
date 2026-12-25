#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
docker build -t mesh-demo:1 app
