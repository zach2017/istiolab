#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
k get nodes
k get pods,svc,pdb -A -o wide
k get gateways.networking.istio.io,virtualservices,destinationrules,telemetries -A
k -n demo get endpointslices -o wide
k -n demo get events --sort-by=.metadata.creationTimestamp | tail -30
