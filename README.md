# Working KEDA Demo: Spring Boot Thread Saturation + User Impact + Grafana + Loki on k3d

This package is built for a reliable local demo on **k3d** using:
- Spring Boot app with a **small thread pool** and **queue backlog**
- **Prometheus + Grafana** from kube-prometheus-stack
- **Loki + Promtail** for logs
- **KEDA** for backlog-driven scaling
- **k6** for load generation
- a Grafana dashboard JSON with **User Impact** as the hero panel

## Architecture

Traffic -> Spring Boot `/api/work` -> tiny thread pool saturates -> backlog grows ->
Prometheus scrapes metrics -> KEDA scales on backlog -> Grafana shows user impact,
latency, errors, saturation, CPU, memory, replicas, and Loki logs.

## Why this demo works

A normal CPU-only HPA often reacts too late because the real problem is **request wait time and queue backlog**, not raw CPU. This demo makes that visible.

---

## Prerequisites

Install locally:
- Docker
- kubectl
- Helm v3
- k3d
- Java 17+
- Maven 3.9+
- curl

Optional but useful:
- jq

---

## Quick start

Run the scripts in this order:

```bash
chmod +x scripts/*.sh
./scripts/01-create-k3d-cluster.sh
./scripts/02-install-observability.sh
./scripts/03-build-import-app.sh
./scripts/04-deploy-demo.sh
```

Then in a new terminal:

```bash
./scripts/06-run-k6.sh
```

Open Grafana:
- http://localhost:3001
- user: `admin`
- password: `admin123`

Import the dashboard JSON:
- `grafana/hello-keda-demo-dashboard.json`

---

## What to show in the live demo

1. Start healthy: 1 replica, low user impact, low latency.
2. Run k6 load. The app queue fills because the thread pool is tiny.
3. Show **User Impact Score** rise first.
4. Show queue backlog and active threads max out.
5. Show CPU is not the main signal.
6. Show Loki logs: request queued / rejected.
7. Show KEDA scale out on `demo_queue_backlog`.
8. Show user impact fall as replicas come up.

---

## User impact formula

The app publishes a simple gauge:

```text
user_impact = min(100,
  queueBacklog * 12 +
  activeThreads * 10 +
  rejectedRequestsDelta * 20)
```

Interpretation:
- 0-30 healthy
- 31-60 degrading
- 61-100 critical

This is intentionally simple for demo storytelling.

---

## Cluster details

The cluster name is `keda-demo`.
Namespaces:
- `monitoring`
- `keda`
- `demo`
- `logging`

---

## Loki notes

This package uses a **simple single-binary Loki** install for local reliability.
If you had issues earlier, this version avoids the more complex distributed chart settings.

Services created:
- `loki.logging.svc.cluster.local`
- `promtail.logging.svc.cluster.local`

If logs do not appear:

```bash
kubectl get pods -n logging
kubectl logs -n logging daemonset/promtail
kubectl logs -n logging deployment/loki
```

---

## Useful checks

```bash
kubectl get pods -A
kubectl get scaledobject -n demo
kubectl get hpa -n demo
kubectl logs -n demo deploy/hello-keda-demo
kubectl top pods -n demo
```

Prometheus targets:
- http://localhost:9090/targets

Grafana:
- http://localhost:3001

App:
- http://localhost:8080/api/hello
- http://localhost:8080/api/work?sleepMs=10000

---

## Files

- `app/` Spring Boot app
- `k8s/` Kubernetes manifests
- `scripts/` cluster/install/deploy scripts
- `grafana/hello-keda-demo-dashboard.json` Grafana dashboard with User Impact
- `k6/load.js` load script
- `loki/values.yaml` working Loki values for local demo

