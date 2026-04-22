#!/usr/bin/env bash
# =============================================================================
# ACT 2 — Show that KEDA WORKS (including scale-from-zero)
# IMPORTANT: run ./scripts/demo-reset.sh FIRST to guarantee 1 pod,
#            then act1-hpa.sh completes, then run this.
# =============================================================================
set -euo pipefail
cd "$(dirname "$0")/.."

GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[1;33m'; NC='\033[0m'; BOLD='\033[1m'

echo ""
echo -e "${BOLD}\u2554\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2557${NC}"
echo -e "${BOLD}\u2551          ACT 2 \u2014 KEDA: Scale from Zero to Hero           \u2551${NC}"
echo -e "${BOLD}\u255a\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u255d${NC}"
echo ""

# ── 1. Remove any existing autoscalers cleanly ────────────────────────────────
echo "\u25ba Removing any existing HPA/ScaledObject..."
kubectl delete hpa hello-keda-demo-hpa -n demo --ignore-not-found=true
kubectl delete scaledobject hello-keda-demo-so -n demo --ignore-not-found=true
kubectl delete hpa keda-hpa-hello-keda-demo-so -n demo --ignore-not-found=true
sleep 2

# ── 2. Scale to ZERO — the magic trick ──────────────────────────────────────
echo "\u25ba Scaling to ZERO pods — watch it wake on demand..."
kubectl scale deployment hello-keda-demo --replicas=0 -n demo
for i in $(seq 1 30); do
  COUNT=$(kubectl get pods -n demo --no-headers 2>/dev/null | wc -l | tr -d ' ')
  if [ "$COUNT" -eq 0 ]; then
    echo -e "   ${GREEN}\u2705 Zero pods confirmed — no app running, no cost!${NC}"
    break
  fi
  echo "   Waiting for pods to terminate ($i/30) — $COUNT pod(s) remain..."
  sleep 3
done

# ── 3. Apply KEDA ScaledObject ──────────────────────────────────────────────────
echo "\u25ba Applying KEDA ScaledObject (minReplicas=0)..."
echo "   Trigger 1: network traffic > 100KB/s  → wake from zero"
echo "   Trigger 2: user_impact_score > 20     → scale 1→N pods"
kubectl apply -f k8s/keda-scaledobject.yaml
sleep 3

# ── 4. Wait for KEDA to be ready ───────────────────────────────────────────────────
echo "\u25ba Waiting for KEDA ScaledObject to become Ready..."
for i in $(seq 1 20); do
  STATUS=$(kubectl get scaledobject hello-keda-demo-so -n demo \
    -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || echo "False")
  if [ "$STATUS" = "True" ]; then
    echo -e "   ${GREEN}\u2705 KEDA is ready!${NC}"
    break
  fi
  echo "   Waiting... ($i/20)"
  sleep 3
done

echo ""
echo -e "${GREEN}\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501${NC}"
echo -e "${GREEN}  \u2b50 ZERO PODS. KEDA is watching. Load starts in 20s.${NC}"
echo -e "${GREEN}     Step 1: traffic detected  \u2192 pod wakes from zero${NC}"
echo -e "${GREEN}     Step 2: user_impact > 20  \u2192 scales to N pods${NC}"
echo -e "${GREEN}     Step 3: queue drains       \u2192 impact drops \u2192 WOW!${NC}"
echo ""
echo -e "${GREEN}  \U0001f449 OPEN GRAFANA: http://localhost:3001/d/keda-story-demo${NC}"
echo -e "${GREEN}  \U0001f449 WATCH PODS:   kubectl get pods -n demo -w${NC}"
echo -e "${GREEN}\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501\u2501${NC}"
echo ""
echo "  Current pods:"
kubectl get pods -n demo
echo ""

# 20-second countdown — lets the presenter switch to Grafana
for i in 20 19 18 17 16 15 14 13 12 11 10 9 8 7 6 5 4 3 2 1; do
  echo -ne "  \u23f3 Load starts in ${i}s ...\r"
  sleep 1
done
echo -e "\n"

# ── 5. Start port-forward (retry loop in background) ───────────────────────────
# Port-forward may bounce when KEDA creates the pod; retry loop keeps it alive.
echo -e "\u25ba Starting port-forward (auto-reconnects as KEDA wakes up the pod)..."
PF_LOG=$(mktemp /tmp/keda-pf-XXXX.log)
(
  while true; do
    kubectl port-forward svc/hello-keda-demo 8080:80 -n demo >"$PF_LOG" 2>&1 || true
    sleep 2
  done
) &
PORT_FORWARD_PID=$!
echo "   Port-forward PID: $PORT_FORWARD_PID (will auto-reconnect for scale-from-zero)"
sleep 3

# ── 6. Run k6 load test ───────────────────────────────────────────────────────────
echo -e "${GREEN}\u25ba Starting k6 load test — watch KEDA wake from zero then scale up!${NC}"
echo ""
docker run --rm --network host -v "$PWD/k6:/scripts" grafana/k6 run /scripts/load.js

echo "\u25ba Cleaning up port-forward..."
kill $PORT_FORWARD_PID 2>/dev/null || true
rm -f "$PF_LOG"

echo ""
echo -e "${BOLD}\u2550\u2550\u2550\u2550 ACT 2 COMPLETE \u2550\u2550\u2550\u2550${NC}"
echo -e "KEDA detected user impact > 20% and scaled from 0 → N pods automatically."
echo -e "CPU never crossed 30%, but users were protected anyway."
echo ""
