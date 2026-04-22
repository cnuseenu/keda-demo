#!/usr/bin/env bash
set -euo pipefail

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null 2>&1 || true
helm repo add grafana https://grafana.github.io/helm-charts >/dev/null 2>&1 || true
helm repo add kedacore https://kedacore.github.io/charts >/dev/null 2>&1 || true
helm repo update

kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace logging --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace keda --dry-run=client -o yaml | kubectl apply -f -

# kube-prometheus-stack
helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  -n monitoring \
  --set grafana.adminPassword=admin123 \
  --set grafana.service.type=NodePort \
  --set grafana.service.nodePort=30080 \
  --set prometheus.service.type=NodePort \
  --set prometheus.service.nodePort=30090 \
  --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false \
  --set prometheus.prometheusSpec.podMonitorSelectorNilUsesHelmValues=false \
  --set grafana.sidecar.dashboards.provider.allowUiUpdates=true \
  --wait

# Loki
helm upgrade --install loki grafana/loki \
  -n logging \
  -f ./loki/values.yaml \
  --wait

# Promtail
helm upgrade --install promtail grafana/promtail \
  -n logging \
  --set "config.clients[0].url=http://loki-gateway.logging.svc.cluster.local/loki/api/v1/push" \
  --wait

# Tempo
helm upgrade --install tempo grafana/tempo \
  -n logging \
  --wait

# KEDA
helm upgrade --install keda kedacore/keda \
  -n keda \
  --wait

# Apply Custom Dashboards and Datasources
echo "Applying custom Grafana dashboards and datasources..."
./scripts/00-update-dashboards.sh
kubectl apply -f k8s/datasources.yaml
kubectl apply -f k8s/keda-dashboard-cm.yaml
kubectl apply -f k8s/hpa-dashboard-cm.yaml

# Trigger a restart if not on a fresh install to ensure sidecar picks up changes
kubectl rollout restart deployment -n monitoring -l app.kubernetes.io/name=grafana 2>/dev/null || true

echo "Observability stack installed."
echo "Grafana    -> http://localhost:3001"
echo "Prometheus -> http://localhost:9090"
