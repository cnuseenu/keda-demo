#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Helper to generate a ConfigMap from a JSON dashboard
gen_cm() {
    local json_path=$1
    local cm_name=$2
    local cm_ns=$3
    local dashboard_key=$4
    local target_yaml=$5

    echo "Generating $target_yaml from $json_path..."
    
    python3 <<EOF
import json
with open('$json_path') as f:
    dashboard = json.load(f)

dashboard_str = json.dumps(dashboard, indent=2)
indented = "\n".join("    " + line for line in dashboard_str.split("\n"))

cm = f"""apiVersion: v1
kind: ConfigMap
metadata:
  name: $cm_name
  namespace: $cm_ns
  labels:
    grafana_dashboard: "1"
data:
  $dashboard_key: |-
{indented}
"""
with open('$target_yaml', 'w') as f:
    f.write(cm)
EOF
}

# 1. Update KEDA Story Dashboard
gen_cm "grafana/keda-story-dashboard.json" "keda-dashboard" "monitoring" "keda-dashboard.json" "k8s/keda-dashboard-cm.yaml"

# 2. Update HPA Dashboard
gen_cm "grafana/hpa-dashboard.json" "hpa-dashboard" "monitoring" "hpa-dashboard.json" "k8s/hpa-dashboard-cm.yaml"

echo "✅ All dashboard ConfigMaps updated from JSON sources."
