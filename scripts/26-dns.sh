#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
client 'import socket
for host in ["api","api.demo.svc.cluster.local","istio-ingressgateway.istio-ingress.svc.cluster.local"]:
    print(host,socket.gethostbyname(host))'
