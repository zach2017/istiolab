#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
visit "$edge" green 0
scripts/13-smoke.sh
