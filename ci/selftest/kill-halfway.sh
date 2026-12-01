#!/usr/bin/env bash
# Self-test for cleanup: the first smoke run is killed by `timeout` while the
# app and sidecar are up, then a second run must start cleanly on the same ports.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"

set +e
timeout 60 "$here/smoke.sh" --slow
first=$?
set -e

# 124 means timeout killed a run that was still going, so it got past start-up.
if [[ "$first" -ne 124 ]]; then
  echo "Expected the first run to be killed by timeout (124), got $first" >&2
  exit 1
fi
echo "First run was killed halfway. Starting the second run."

"$here/smoke.sh"
