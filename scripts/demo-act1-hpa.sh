#!/usr/bin/env bash
# =============================================================================
# ACT 1 — Show that CPU-based HPA FAILS
#
# What happens:
#   - Threads sleep for 30s each → CPU stays near 0%
#   - Queue fills to 5 → requests get 429 errors → users suffer
#   - HPA sees CPU < 30% threshold → "looks fine to me" → stays at 1 replica
#   - Audience sees: 429 errors rising, replicas stuck at 1, CPU flat
# =============================================================================
set -euo pipefail
cd "$(dirname "$0")/.."

RED='\033[0;31m'; YELLOW='\033[1;33m'; NC='\033[0m'; BOLD='\033[1m'

echo ""
echo -e "${BOLD}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║          ACT 1 — CPU HPA: Watch It Fail                 ║${NC}"
echo -e "${BOLD}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""

# ── 1. Clean slate: remove any KEDA ScaledObject and its internal HPA ────
echo "► Removing KEDA ScaledObject and internal HPA..."
kubectl delete scaledobject hello-keda-demo-so -n demo --ignore-not-found=true
kubectl delete hpa -n demo -l app.kubernetes.io/managed-by=keda-operator --ignore-not-found=true
sleep 3

# ── 2. Apply the CPU-based HPA ────────────────────────────────────────────
echo "► Applying CPU-based HPA (threshold: 30% CPU)..."
kubectl apply -f k8s/hpa-cpu.yaml
sleep 3

# ── 3. Reset deployment to 1 replica ─────────────────────────────────────
kubectl scale deployment hello-keda-demo --replicas=1 -n demo
kubectl rollout status deployment/hello-keda-demo -n demo --timeout=60s

echo ""
echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${YELLOW}  HPA deployed. Threshold = 30% CPU.${NC}"
echo ""
echo -e "${YELLOW}  👉 OPEN GRAFANA: http://localhost:3001/d/keda-story-demo${NC}"
echo -e "${YELLOW}  👉 WATCH:  kubectl get hpa -n demo --watch${NC}"
echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo -e "  Current state — HPA says:"
kubectl get hpa -n demo
echo ""

# ── 4. Start the load test ────────────────────────────────────────────────
echo -e "${RED}► Starting load test... watch the 429 errors climb while replicas stay at 1!${NC}"
echo ""
echo -e "► Starting temporary port-forward for the load test..."
kubectl port-forward svc/hello-keda-demo 8080:80 -n demo > /dev/null 2>&1 &
PORT_FORWARD_PID=$!
sleep 2

docker run --rm --network host -v "$PWD/k6:/scripts" grafana/k6 run /scripts/load.js

echo "► Cleaning up port-forward..."
kill $PORT_FORWARD_PID 2>/dev/null || true

echo ""
echo -e "${BOLD}════ ACT 1 COMPLETE ════${NC}"
echo -e "HPA saw low CPU and refused to scale."
echo -e "Users suffered 429 errors the entire time."
echo -e "Now run:  ./scripts/demo-act2-keda.sh"
echo ""
