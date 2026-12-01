#!/usr/bin/env bash
# Poll a URL until it returns any 2xx status. Exit 1 on timeout.
# Usage: wait-for-http.sh <url> <timeout-seconds>
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <url> <timeout-seconds>" >&2
  exit 2
fi

url="$1"
timeout="$2"
deadline=$((SECONDS + timeout))

while true; do
  code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$url" || true)"
  if [[ "$code" =~ ^2[0-9][0-9]$ ]]; then
    echo "$url is up (HTTP $code)"
    exit 0
  fi
  if ((SECONDS >= deadline)); then
    echo "Timed out after ${timeout}s waiting for $url (last status: ${code:-none})" >&2
    exit 1
  fi
  sleep 2
done
