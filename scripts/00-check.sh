#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
for cmd in docker kind kubectl helm; do command -v "$cmd"; done
docker info >/dev/null
kind version
helm version --short
kubectl version --client
command -v istioctl || echo "Optional: install istioctl 1.32.2 for proxy inspection"
