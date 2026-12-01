#!/usr/bin/env bash
# Self-test for aspire-run-check.sh: with SELFTEST_BROKEN_COMPONENT=true the fixture
# AppHost gives the Dapr sidecar a component that can't load. The check must fail
# because of the sidecar, not pass and not time out.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
# In CI the shared checkout is in .ci-shared/, which is what the demos use. Fall back to
# this repo's own scripts for local runs.
if [[ -d "$here/../../.ci-shared/ci" ]]; then
  ci_dir="$(cd "$here/../../.ci-shared/ci" && pwd)"
else
  ci_dir="$(cd "$here/.." && pwd)"
fi
echo "Using shared scripts from $ci_dir"

out="$(mktemp)"
trap 'rm -f "$out"' EXIT

set +e
SELFTEST_BROKEN_COMPONENT=true "$ci_dir/aspire-run-check.sh" "$here/AppHost/AppHost.csproj" "${1:-240}" >"$out" 2>&1
code=$?
set -e
cat "$out"
echo "aspire-run-check.sh exited with $code"

if [[ "$code" -ne 1 ]]; then
  echo "FAIL: expected exit code 1 for a broken Dapr component, got $code" >&2
  exit 1
fi
if grep -q '^Timed out' "$out"; then
  echo "FAIL: the check timed out instead of spotting the broken sidecar" >&2
  exit 1
fi
if ! grep -qE '^(Dapr sidecar|Resource) app-dapr-cli ' "$out"; then
  echo "FAIL: the check failed, but not because of the app-dapr-cli sidecar" >&2
  exit 1
fi
echo "OK: aspire-run-check.sh failed on the broken Dapr component, as expected"
