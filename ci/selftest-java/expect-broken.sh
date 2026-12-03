#!/usr/bin/env bash
# Self-test for java-build-test.yml: with SELFTEST_BREAK=true the state test expects a wrong
# value. The build must fail because of that assertion, not pass and not fail for another reason.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
cd "$here"

out="$(mktemp)"
trap 'rm -f "$out"' EXIT

set +e
SELFTEST_BREAK=true DAPR_IMAGE_TAG="${DAPR_IMAGE_TAG:-1.19.2}" ./mvnw -B verify >"$out" 2>&1
code=$?
set -e
cat "$out"
echo "mvnw exited with $code"

if [[ "$code" -eq 0 ]]; then
  echo "FAIL: expected the build to fail with SELFTEST_BREAK=true, but it passed" >&2
  exit 1
fi
if ! grep -q 'expected: <wrong value> but was: <hello>' "$out"; then
  echo "FAIL: the build failed, but not on the broken assertion" >&2
  exit 1
fi
echo "OK: the build failed on the broken assertion, as expected"
