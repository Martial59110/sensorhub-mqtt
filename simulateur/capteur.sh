#!/usr/bin/env bash
set -euo pipefail

mq_pub() { docker exec -i mosquitto mosquitto_pub "$@"; }

id=$1

if [ -z "$id" ]; then
  echo "usage: $0 <id>" >&2
  exit 1
fi

mq_pub -t "sensorhub/$id/status" -m online -q 1 -r

while true; do
  ts=$(date -u +%Y-%m-%dT%H:%M:%SZ)
  temp=$((18 + RANDOM % 8))
  humidity=$((40 + RANDOM % 30))
  echo "{\"v\":1,\"ts\":\"$ts\",\"temperature\":$temp,\"humidity\":$humidity}"
  sleep 5
done | mq_pub -i "$id" -t "sensorhub/$id/telemetry" -l \
  --will-topic "sensorhub/$id/status" \
  --will-payload offline \
  --will-qos 1 \
  --will-retain
