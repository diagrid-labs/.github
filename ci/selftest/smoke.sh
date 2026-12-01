#!/usr/bin/env bash
# Self-test smoke script: starts the fixture with `dapr run -f`, runs one
# workflow to completion, and stops the run. Exits non-zero on any failure.
set -euo pipefail

# Options for the self-test workflow:
#   --break-component  corrupt the state store component so the sidecar fails to start
#   --slow             after the workflow completes, keep the run going (for kill tests)
break_component=false
slow=false
for arg in "$@"; do
  case "$arg" in
    --break-component) break_component=true ;;
    --slow) slow=true ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

here="$(cd "$(dirname "$0")" && pwd)"
# In CI the shared checkout is in .ci-shared/, which is what the demos use. Fall back to
# this repo's own scripts for local runs.
if [[ -d "$here/../../.ci-shared/ci" ]]; then
  ci_dir="$(cd "$here/../../.ci-shared/ci" && pwd)"
else
  ci_dir="$(cd "$here/.." && pwd)"
fi
echo "Using shared scripts from $ci_dir"
port=3599
log="$(mktemp)"

cd "$here"
if [[ "$break_component" == true ]]; then
  sed -i.bak 's/state.sqlite/state.doesnotexist/' components/statestore.yaml
  rm -f components/statestore.yaml.bak
fi

dapr run -f dapr.yaml >"$log" 2>&1 &
run_pid=$!

cleanup() {
  dapr stop -f dapr.yaml >/dev/null 2>&1 || true
  kill "$run_pid" 2>/dev/null || true
  wait "$run_pid" 2>/dev/null || true
  rm -f "$log"
}
trap cleanup EXIT
trap 'exit 143' TERM INT

if ! "$ci_dir/wait-for-http.sh" "http://localhost:$port/v1.0/healthz" 120; then
  echo "Dapr sidecar did not become healthy. dapr run output:"
  cat "$log"
  exit 1
fi

id="selftest-$(date +%s)-$$"
curl -fsS -X POST "http://localhost:$port/v1.0/workflows/dapr/HelloWorkflow/start?instanceID=$id" \
  -H 'Content-Type: application/json' -d '"Dapr"'
echo
"$ci_dir/wait-for-workflow.sh" "$port" "$id" 60 COMPLETED || { cat "$log"; exit 1; }
echo "Smoke OK"

if [[ "$slow" == true ]]; then
  echo "Slow mode: keeping the run going"
  sleep 300 &
  wait $!
fi
