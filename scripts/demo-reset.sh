#!/usr/bin/env bash
# =============================================================================
# RESET — Clean slate between acts.
# Removes all autoscalers, kills k6, and WAITS until exactly 1 pod is ready.
# Must complete before running demo-act1-hpa.sh or demo-act2-keda.sh.
# =============================================================================
set -euo pipefail
cd "$(dirname "$0")/.."

BOLD='\033[1m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'

echo ""
echo -e "${BOLD}► Killing any running k6 load tests...${NC}"
docker ps -q --filter ancestor=grafana/k6 | xargs -r docker kill 2>/dev/null || true

echo -e "${BOLD}► Removing CPU HPA...${NC}"
kubectl delete hpa hello-keda-demo-hpa -n demo --ignore-not-found=true

echo -e "${BOLD}► Removing KEDA ScaledObject...${NC}"
kubectl delete scaledobject --all -n demo --ignore-not-found=true
kubectl delete hpa -n demo -l app.kubernetes.io/managed-by=keda-operator --ignore-not-found=true

echo -e "${BOLD}► Removing KEDA-managed HPA...${NC}"
kubectl delete hpa keda-hpa-hello-keda-demo-so -n demo --ignore-not-found=true

echo -e "${BOLD}► Scaling deployment to exactly 1 replica...${NC}"
kubectl scale deployment hello-keda-demo --replicas=1 -n demo

echo -e "${BOLD}► Waiting for all extra pods to TERMINATE (critical!)...${NC}"
kubectl rollout status deployment/hello-keda-demo -n demo --timeout=120s

# Extra check: wait until there is exactly 1 Running pod
echo -e "${BOLD}► Confirming exactly 1 pod is running...${NC}"
for i in $(seq 1 30); do
  RUNNING=$(kubectl get pods -n demo --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l | tr -d ' ')
  if [ "$RUNNING" -eq 1 ]; then
    echo -e "   ${GREEN}✅ 1 pod running — ready for demo${NC}"
    break
  fi
  echo "   Pod count: $RUNNING (waiting for extras to terminate)..."
  sleep 3
done

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
kubectl get pods -n demo
echo ""
echo -e "${YELLOW}Ready!"
echo -e "  Act 1 (HPA fails):  ./scripts/demo-act1-hpa.sh"
echo -e "  Act 2 (KEDA works): ./scripts/demo-act2-keda.sh${NC}"
echo ""
