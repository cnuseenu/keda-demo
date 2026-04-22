#!/usr/bin/env bash
set -euo pipefail

docker run --rm --network host -v "$PWD/k6:/scripts" grafana/k6 run /scripts/load.js
