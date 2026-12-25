#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
for pod in $(k -n demo get pods -l app=api -o name); do
  k -n demo exec "$pod" -c app -- rm -f /tmp/unready
done
k -n demo wait --for=condition=Ready pod -l app=api --timeout=90s
