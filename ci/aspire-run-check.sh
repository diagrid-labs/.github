#!/usr/bin/env bash
# Start an Aspire AppHost with `aspire run` and wait until every resource is
# running (and healthy, where it has health checks), then stop it again.
# Exit 1 on timeout or when a resource fails to start.
# Usage: aspire-run-check.sh <apphost-csproj> <timeout-seconds>
# Needs the Aspire CLI (13.x or newer, for `aspire describe`) and jq on the PATH.
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <apphost-csproj> <timeout-seconds>" >&2
  exit 2
fi

apphost="$1"
timeout="$2"
log="$(mktemp)"
run_pid=""

cleanup() {
  local code=$?
  trap - EXIT
  aspire stop --apphost "$apphost" --non-interactive --nologo >/dev/null 2>&1 || true
  if [[ -n "$run_pid" ]]; then
    # Stop the whole process tree started by `aspire run`.
    pkill -TERM -P "$run_pid" 2>/dev/null || true
    kill -TERM "$run_pid" 2>/dev/null || true
    wait "$run_pid" 2>/dev/null || true
  fi
  rm -f "$log"
  exit "$code"
}
trap cleanup EXIT

aspire run --project "$apphost" --non-interactive --nologo >"$log" 2>&1 &
run_pid=$!

deadline=$((SECONDS + timeout))
summary=""

while true; do
  if ! kill -0 "$run_pid" 2>/dev/null; then
    echo "aspire run exited before the resources were ready. Output:" >&2
    cat "$log" >&2
    exit 1
  fi

  json="$(aspire describe --apphost "$apphost" --format json --non-interactive --nologo 2>/dev/null || true)"
  # Resources look like {name, displayName, state, healthStatus}. Hidden resources
  # are left out by `aspire describe` already.
  if [[ -n "$json" ]] && jq -e '.resources' >/dev/null 2>&1 <<<"$json"; then
    summary="$(jq -r '.resources[] | "\(.displayName // .name): \(.state // "unknown") \(.healthStatus // "")"' <<<"$json")"

    if jq -e 'any(.resources[]; (.state // "") | test("^(FailedToStart|RuntimeUnhealthy)$"))' >/dev/null <<<"$json"; then
      echo "A resource failed to start:" >&2
      echo "$summary" >&2
      echo "aspire run output:" >&2
      cat "$log" >&2
      exit 1
    fi

    if jq -e '(.resources | length) > 0 and all(.resources[]; ((.state // "") | test("^(Running|Finished)$")) and ((.healthStatus // "Healthy") == "Healthy"))' >/dev/null <<<"$json"; then
      echo "All resources are up:"
      echo "$summary"
      exit 0
    fi
  fi

  if ((SECONDS >= deadline)); then
    echo "Timed out after ${timeout}s waiting for the resources of $apphost. Last state:" >&2
    echo "${summary:-<no resources reported>}" >&2
    echo "aspire run output:" >&2
    cat "$log" >&2
    exit 1
  fi
  sleep 3
done
