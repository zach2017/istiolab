#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
probe http://api/api/items
probe http://market/market/data
probe "$edge/api/items"
probe "$edge/market/data"
