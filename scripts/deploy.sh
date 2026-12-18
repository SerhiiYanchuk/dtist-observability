#!/usr/bin/env bash
# Starts all three parts on the server: EFK stack, monitoring stack, DtistApi.
# Called on the server by terraform/user-data.sh.tftpl (first boot) and scripts/update.sh (new commits).
# Can be re-run manually over SSH:
#   sudo bash /opt/dtist-observability/scripts/deploy.sh
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> 1. EFK: Elasticsearch, Fluentd, Kibana (waits until Elasticsearch is healthy)"
sudo docker compose up -d --build

echo "==> 2. Monitoring: Prometheus, Grafana"
sudo docker compose -f monitoring/docker-compose.yml up -d

echo "==> 3. DtistApi (.NET build inside Docker, 2-4 min on the first run)"
sudo docker compose -f docker-compose.app.yml up -d --build

echo "==> 4. Waiting for the API"
for i in $(seq 1 60); do
  if curl -fs http://localhost:5080/health > /dev/null; then
    echo "API is up"
    break
  fi
  sleep 2
done

sudo docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
