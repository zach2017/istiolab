#!/usr/bin/env bash
source "$(dirname "$0")/workers.sh"
verify_worker
k wait --for=condition=Ready "node/$east" "node/$west" --timeout=120s
k label node "$east" lab.example/wing=east --overwrite
k label node "$west" lab.example/wing=west --overwrite
k get nodes -L lab.example/wing
