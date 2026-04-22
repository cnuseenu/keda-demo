/**
 * KEDA Demo — Load Script
 *
 * Thread pool capacity: 2 workers + 5 queue = 7 total slots.
 * sleepMs=8000: each accepted request holds its thread for 8s.
 *
 * At 12 VUs:
 *   - 2 fill the worker threads (sleeping 8s each)
 *   - 5 fill the queue (waiting for a free thread)
 *   - 5 get REJECTED → 429 Too Many Requests
 *   - user_impact = queue(5)×12 + active(2)×10 = 80 → KEDA fires
 *
 * WHY 8s instead of 30s?
 *   30s threads mean each pod takes ~30s to drain its queue after scaling.
 *   8s threads drain in ~8s — the audience sees 200s replace 429s in real time.
 *   CPU still stays near 0% (threads sleep, not compute). HPA still blind.
 *
 * Option A — Client retry: VUs retry on 429 so the audience sees
 *   rejected requests SUCCEED after KEDA adds pods.
 * Option C — Recovery phase: a 60s stage to keep load alive while
 *   scaled pods are warm, making the rescue clearly visible in Grafana.
 */
import http from 'k6/http';
import { sleep, check } from 'k6';
import { Counter } from 'k6/metrics';

// Custom counters — visible in k6 summary and can be fed to Grafana
const rescued  = new Counter('requests_rescued_by_keda');   // 429 → 200 on retry
const rejected = new Counter('requests_rejected_429');       // never recovered

export const options = {
  stages: [
    { duration: '30s',  target: 4  },  // Ramp: 2 threads busy + 2 queued → impact ~44
    { duration: '60s',  target: 10 },  // Build: pool full + 3 overflow   → first 429s
    { duration: '120s', target: 15 },  // Peak: KEDA scales. 200s begin replacing 429s.
    { duration: '60s',  target: 12 },  // ★ Recovery: scaled pods absorb load; retries succeed
    { duration: '30s',  target: 0  },  // Drain: load drops → KEDA cools down
  ],
  thresholds: {
    // 429s are the STORY — HPA ignores them, KEDA acts on them
    'http_req_duration': ['p(95)<50000'],
    // After KEDA scales, the rescue rate should dominate rejections
    'requests_rejected_429': ['count<200'],
  },
};

export default function () {
  // 3s sleep: threads stay blocked → CPU stays flat → HPA stays blind
  // (3s is enough to saturate the pool and short enough to drain fast after scale-out)
  let res = http.get('http://localhost:8080/api/work?sleepMs=3000', {
    timeout: '20s',
    headers: { 'Connection': 'close' },
  });

  // ── Option A: Retry on 429 ──────────────────────────────────────────────
  // On 429, wait just 5s and retry once. With 8s threads, new KEDA-scaled
  // pods will have capacity within ~8s of coming online.
  // Keep it simple: 1 retry only — we want VUs ACTIVE, not sleeping.
  const MAX_RETRIES = 2; // 1 retry = 2 total attempts
  let attempts = 1;

  while (res.status === 429 && attempts < MAX_RETRIES) {
    console.log(`[VU ${__VU}] 429 → backing off 5s → retry (KEDA scaling should help)...`);
    sleep(5); // short wait — 3s threads drain fast, 5s is enough
    res = http.get('http://localhost:8080/api/work?sleepMs=3000', { 
      timeout: '20s', 
      headers: { 'Connection': 'close' } 
    });
    attempts++;
  }

  // Record outcome
  if (res.status === 200 && attempts > 1) {
    rescued.add(1);  // ★ Was rejected, now succeeds = "rescued by KEDA scaling"
  } else if (res.status === 429) {
    rejected.add(1); // Still rejected after retry
  }

  check(res, {
    '200 OK (rescued)': (r) => r.status === 200,
    '429 rejected':     (r) => r.status === 429,
  });

  // 1s pause between iterations
  sleep(1);
}
