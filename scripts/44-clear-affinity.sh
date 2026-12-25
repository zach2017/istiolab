#!/usr/bin/env bash
source "$(dirname "$0")/workers.sh"
k wait --for=condition=Ready "node/$east" "node/$west" --timeout=60s
scripts/05-istiod.sh
scripts/06-ingress.sh
scripts/08-apps.sh
k -n demo patch deployment client --type merge -p '{"spec":{"template":{"spec":{"nodeSelector":null}}}}'
k -n demo rollout status deployment/client --timeout=180s
k label node "$east" "$west" lab.example/wing-
scripts/13-smoke.sh
