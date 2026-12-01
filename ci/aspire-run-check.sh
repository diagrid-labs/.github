#!/usr/bin/env bash
# Start an Aspire AppHost with `aspire run`, wait until every resource is up, then
# stop it again. "Up" means:
#   - Running, and Healthy where the resource has health checks;
#   - or Finished/Exited with exit code 0 (one-shot resources such as init steps);
#   - or NotStarted without ever having started (resources declared with
#     .WithExplicitStart(), which only start when someone clicks Start);
#   - and, for each Dapr sidecar (`<name>-dapr-cli`), daprd answers 2xx on
#     /v1.0/healthz, which it only does once its components have loaded.
# Exit 1 on timeout or when a resource fails: FailedToStart, RuntimeUnhealthy,
# Finished/Exited with a non-zero exit code, a sidecar or a resource that served
# endpoints exiting at all, or a sidecar log with `level=fatal` or a component
# init error.
# Usage: aspire-run-check.sh <apphost-csproj> <timeout-seconds>
# Needs the Aspire CLI (13.x or newer, for `aspire describe` and `aspire logs`),
# jq and curl on the PATH.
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
    # `aspire run` runs in its own process group (job control below), so this reaches
    # DCP, the daprd sidecars and the app processes too, not only the direct child.
    kill -TERM -- "-$run_pid" 2>/dev/null || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      kill -0 -- "-$run_pid" 2>/dev/null || break
      sleep 0.5
    done
    kill -KILL -- "-$run_pid" 2>/dev/null || true
    { wait "$run_pid"; } 2>/dev/null || true
  fi
  rm -f "$log"
  exit "$code"
}
trap cleanup EXIT
# A timeout or Ctrl+C sends TERM/INT to this script: exit so the EXIT trap cleans up.
trap 'exit 143' TERM INT

resource_logs() {
  aspire logs "$1" --apphost "$apphost" --non-interactive --nologo 2>/dev/null || true
}

# fail <message> [resource whose logs to show]
fail() {
  echo "$1" >&2
  echo "$summary" >&2
  if [[ -n "${2:-}" ]]; then
    echo "Last log lines of $2:" >&2
    resource_logs "$2" | tail -n 40 >&2 || true
  fi
  echo "aspire run output:" >&2
  cat "$log" >&2
  exit 1
}

# Job control puts each background job in its own process group (pgid = its pid),
# which works on Linux and macOS (setsid is not available on macOS).
set -m
aspire run --project "$apphost" --non-interactive --nologo >"$log" 2>&1 &
run_pid=$!
set +m

deadline=$((SECONDS + timeout))
summary=""
# JSON array of the resources that have served endpoints (URLs). Such a resource is
# meant to keep running, so it exiting is a failure, even with exit code 0.
served='[]'

# Shared jq definitions. A Dapr sidecar is the CommunityToolkit `<name>-dapr-cli`
# resource, which runs `dapr run`.
# shellcheck disable=SC2016 # jq code: the $ names are jq variables.
jq_defs='
  def name: .displayName // .name;
  def sidecar: (name | test("-dapr-cli$")) and ((.properties["resource.appArgs"] // [])[0] == "run");
  def stopped: (.state // "") | test("^(Finished|Exited)$");
  # Finished without an exit code passed in v1; Exited without one is a failure.
  def exit_code: .exitCode // (if .state == "Finished" then 0 else -1 end);
  # .WithExplicitStart() resources sit in NotStarted and never get a start time.
  def explicit_start: .state == "NotStarted" and .startTimestamp == null;
  def failed($served):
    ((.state // "") | test("^(FailedToStart|RuntimeUnhealthy)$"))
    or (stopped and (exit_code != 0 or sidecar or (name as $n | any($served[]; . == $n))));
  def up:
    (.state == "Running" and ((.healthStatus // "Healthy") == "Healthy"))
    or (stopped and exit_code == 0)
    or explicit_start;
  def dapr_http_url:
    (.properties["resource.appArgs"] // []) as $a
    | ([range(0; $a | length) | select($a[.] == "--dapr-http-port")] | first) as $i
    | if $i != null then "http://localhost:\($a[$i + 1])"
      else ((.urls // []) | map(select(.name == "http")) | first | .url // "") end;
'

while true; do
  if ! kill -0 "$run_pid" 2>/dev/null; then
    echo "aspire run exited before the resources were ready. Output:" >&2
    cat "$log" >&2
    exit 1
  fi

  json="$(aspire describe --apphost "$apphost" --format json --non-interactive --nologo 2>/dev/null || true)"
  # Resources look like {name, displayName, state, healthStatus, exitCode, startTimestamp,
  # urls, properties}. Hidden resources are left out by `aspire describe` already.
  if [[ -n "$json" ]] && jq -e '.resources' >/dev/null 2>&1 <<<"$json"; then
    summary="$(jq -r "$jq_defs"'
      .resources[] | "\(name): \(.state // "unknown") \(.healthStatus // "")"
        + (if .exitCode != null then " (exit code \(.exitCode))" else "" end)
        + (if explicit_start then " (explicit start, left alone)" else "" end)' <<<"$json")"
    served="$(jq -c --argjson served "$served" "$jq_defs"'
      $served + [.resources[] | select((.urls // []) | length > 0) | name] | unique' <<<"$json")"

    failed="$(jq -r --argjson served "$served" "$jq_defs"'
      [.resources[] | select(failed($served)) | name] | first // ""' <<<"$json")"
    if [[ -n "$failed" ]]; then
      fail "Resource $failed failed to start, crashed or exited:" "$failed"
    fi

    # Fail fast on a sidecar that logged a fatal error or a component that failed to
    # load, even while `dapr run` itself keeps running.
    while IFS= read -r sidecar; do
      [[ -n "$sidecar" ]] || continue
      sidecar_log="$(resource_logs "$sidecar")"
      if grep -qE 'level=fatal|Failed to init component' <<<"$sidecar_log"; then
        fail "Dapr sidecar $sidecar logged a fatal error or a component init error:" "$sidecar"
      fi
    done < <(jq -r "$jq_defs"'.resources[] | select(sidecar) | name' <<<"$json")

    if jq -e "$jq_defs"'
      (.resources | length) > 0
      and any(.resources[]; explicit_start | not)
      and all(.resources[]; up)' >/dev/null <<<"$json"; then
      # Every resource looks up. A sidecar reports Healthy as soon as `dapr run` runs,
      # so also ask each daprd whether it has finished loading its components.
      unhealthy=""
      while IFS=$'\t' read -r sidecar url; do
        [[ -n "$sidecar" ]] || continue
        if [[ -z "$url" ]] || ! curl -fsS -m 5 -o /dev/null "$url/v1.0/healthz" 2>/dev/null; then
          unhealthy="$sidecar"
          break
        fi
      done < <(jq -r "$jq_defs"'
        .resources[] | select(sidecar and .state == "Running") | [name, dapr_http_url] | @tsv' <<<"$json")

      if [[ -z "$unhealthy" ]]; then
        echo "All resources are up:"
        echo "$summary"
        exit 0
      fi
      summary+=$'\n'"(waiting for the daprd of $unhealthy to answer /v1.0/healthz)"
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
