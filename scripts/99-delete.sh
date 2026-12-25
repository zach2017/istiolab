#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
[[ ${1:-} == istio-lab ]] || { echo "Pass istio-lab to erase the entire lab cluster"; exit 1; }
kind delete cluster --name istio-lab
