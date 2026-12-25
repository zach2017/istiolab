#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
umask 077
out=$(mktemp -d "$PWD/report.XXXXXX")
echo "$out"
scripts/25-status.sh > "$out/status.txt" 2>&1
scripts/28-logs.sh > "$out/logs.txt" 2>&1
k -n demo get endpointslices -o yaml > "$out/endpoints.yaml"
if command -v istioctl >/dev/null; then
  scripts/29-analyze.sh > "$out/analysis.txt" 2>&1 || echo "Review analysis.txt"
  scripts/30-proxies.sh > "$out/proxies.txt" 2>&1
fi
