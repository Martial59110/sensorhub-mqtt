#!/usr/bin/env bash
set -uo pipefail

seuil=${1:-25}

docker exec -i mosquitto mosquitto_sub -t 'sensorhub/+/telemetry' -F '%p' | while IFS= read -r payload; do
  payload=${payload//$'\r'/}
  [ -z "$payload" ] && continue

  temp=""
  if command -v jq >/dev/null 2>&1; then
    if echo "$payload" | jq -e '.temperature | type == "number"' >/dev/null 2>&1; then
      temp=$(echo "$payload" | jq -r '.temperature')
    fi
  else
    temp=$(printf '%s' "$payload" | grep -o '"temperature":[0-9][0-9.]*' | head -1 | grep -o '[0-9][0-9.]*$')
  fi

  if [ -z "$temp" ]; then
    echo "ignore: payload invalide"
    continue
  fi

  if awk -v t="$temp" -v s="$seuil" 'BEGIN { exit !(t + 0 > s + 0) }'; then
    echo "ALERTE $temp > $seuil"
  fi
done
