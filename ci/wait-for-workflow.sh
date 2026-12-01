#!/usr/bin/env bash
# Poll a Dapr workflow instance until its runtimeStatus matches the expected one.
# Exit 1 on FAILED, TERMINATED (unless expected) or timeout, printing the last response.
# Usage: wait-for-workflow.sh <dapr-http-port> <instance-id> <timeout-seconds> [expected-status]
set -euo pipefail

if [[ $# -lt 3 || $# -gt 4 ]]; then
  echo "Usage: $0 <dapr-http-port> <instance-id> <timeout-seconds> [expected-status]" >&2
  exit 2
fi

port="$1"
instance="$2"
timeout="$3"
expected="${4:-COMPLETED}"
url="http://localhost:${port}/v1.0/workflows/dapr/${instance}"
deadline=$((SECONDS + timeout))
response=""

while true; do
  response="$(curl -s --max-time 5 "$url" || true)"
  status="$(printf '%s' "$response" | sed -n 's/.*"runtimeStatus"[[:space:]]*:[[:space:]]*"\([A-Z_]*\)".*/\1/p' | head -n 1)"
  if [[ "$status" == "$expected" ]]; then
    echo "Workflow $instance reached $status"
    exit 0
  fi
  if [[ "$status" == "FAILED" || "$status" == "TERMINATED" ]]; then
    echo "Workflow $instance ended as $status (expected $expected). Last response:" >&2
    echo "$response" >&2
    exit 1
  fi
  if ((SECONDS >= deadline)); then
    echo "Timed out after ${timeout}s waiting for workflow $instance to reach $expected. Last response:" >&2
    echo "$response" >&2
    exit 1
  fi
  sleep 2
done
