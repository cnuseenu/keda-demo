#!/usr/bin/env bash
set -euo pipefail

k3d cluster delete keda-demo >/dev/null 2>&1 || true
k3d cluster create keda-demo \
  --agents 2 \
  --servers 1 \
  -p "3001:30080@loadbalancer" \
  -p "8080:30081@loadbalancer" \
  -p "9090:30090@loadbalancer" \
  --k3s-arg "--disable=traefik@server:0"

kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace logging --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace keda --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace demo --dry-run=client -o yaml | kubectl apply -f -

echo "k3d cluster created."
