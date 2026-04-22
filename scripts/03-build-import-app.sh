#!/usr/bin/env bash
set -euo pipefail

pushd app >/dev/null
mvn -q clean package -DskipTests
docker build -t hello-keda-demo:latest .
popd >/dev/null

k3d image import hello-keda-demo:latest -c keda-demo

echo "App image built and imported into k3d."
