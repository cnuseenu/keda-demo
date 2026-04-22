#!/usr/bin/env bash
# Deploy base application — no HPA, no KEDA yet
# Run demo-act1-hpa.sh or demo-act2-keda.sh separately to add autoscaling
set -euo pipefail
cd "$(dirname "$0")/.."

kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
kubectl apply -f k8s/servicemonitor.yaml

kubectl rollout restart deploy/hello-keda-demo -n demo
kubectl rollout status deploy/hello-keda-demo -n demo --timeout=180s

echo ""
echo "✅ Demo app deployed (no autoscaler attached yet)."
echo ""
echo "   Next steps:"
echo "   Act 1 (HPA failure):  ./scripts/demo-act1-hpa.sh"
echo "   Act 2 (KEDA success): ./scripts/demo-act2-keda.sh"
echo "   Reset between acts:   ./scripts/demo-reset.sh"
echo ""
