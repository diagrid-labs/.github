# CI for the .NET Dapr demos

Reusable workflows and helper scripts for the demo repos. Each demo has a small
`.github/workflows/ci.yml` that calls them, so a fix lands in one place.

Callers pin to a tag (`@v1`), never `@main`.

## Reusable workflows

| Workflow | Purpose |
|---|---|
| `dotnet-build-test.yml` | Restore, build in Release and run unit tests. Uploads the `.trx` results. |
| `java-build-test.yml` | Sets up Temurin, pre-pulls the Dapr images, builds and tests with Maven. Uploads the surefire and failsafe reports on failure. |
| `dapr-smoke.yml` | Installs Dapr (and optionally the Aspire CLI) and runs a smoke command from the repo root. |
| `notify-scheduled-failure.yml` | Opens or updates a `Scheduled CI failed` issue when the weekly run fails. |

### `dotnet-build-test.yml` inputs

| Input | Default | Meaning |
|---|---|---|
| `build-targets` (required) | | Newline-separated `.sln`, `.slnx` or `.csproj` paths. |
| `test-projects` | `""` | Newline-separated test project paths. Empty skips tests. |
| `global-json-file` | `global.json` | The `global.json` that pins the .NET SDK, relative to the repo root. |
| `artifact-name` | `test-results-trx-<hash>-<attempt>` | Name of the uploaded `.trx` artifact. The default is derived from the inputs, so it is unique per call. |
| `working-directory` | `.` | Folder the dotnet commands run in. Target paths are relative to it. The runner has a newer .NET SDK preinstalled, so the `global.json` must be in this folder or above it, or the pinned SDK isn't used. |

xUnit v3 test projects on the .NET 10 SDK need the Microsoft.Testing.Platform
runner. Opt in with this in `global.json`:

```json
{ "test": { "runner": "Microsoft.Testing.Platform" } }
```

The workflow detects that setting and runs `dotnet test --project ... --report-xunit-trx`.
Without it, it runs `dotnet test ... --logger trx`. The test step supports xUnit v3
under Microsoft.Testing.Platform only: the `--report-xunit-trx` switch is
xUnit-specific, and the VSTest branch isn't exercised by the self-test. MSTest and
NUnit would need a different report switch.

The test results artifact is named `test-results-trx-<hash of the inputs>-<attempt>` by default, which is
unique per call. Set `artifact-name` when you need another name.

### `java-build-test.yml` inputs

| Input | Default | Meaning |
|---|---|---|
| `java-version` | `21` | Temurin JDK version. The Maven repository is cached by `actions/setup-java`. |
| `working-directory` | `.` | Folder the Maven commands run in. |
| `maven-args` | `-B verify` | Arguments for `./mvnw`. It uses `mvn` when the folder has no `mvnw`. |
| `dapr-image-tag` | `1.19.2` | Tag of the daprd image the tests start. Exported as `DAPR_IMAGE_TAG`, which the tests read. |
| `prepull-images` | `daprio/daprd` | Newline-separated image names pulled at `dapr-image-tag` before the tests, 3 attempts each. Add `daprio/placement` and `daprio/scheduler` if the tests start them on the same tag. |
| `artifact-name` | `test-reports-java-<hash>-<attempt>` | Name of the reports artifact, uploaded on failure only. The default is derived from the inputs, so it is unique per call. |

The job id is `build-test`, so a caller job named `build` shows up as `build / build-test`.
The tests must read `DAPR_IMAGE_TAG` themselves (default `1.19.2`). Testcontainers rejects a
daprd tag that differs from the SDK's default unless the image is declared compatible:
`DockerImageName.parse("daprio/daprd:" + tag).asCompatibleSubstituteFor("daprio/daprd:1.19.1")`.
See `ci/selftest-java/src/test/java/selftest/DaprStateTest.java`.

### `dapr-smoke.yml` inputs

| Input | Default | Meaning |
|---|---|---|
| `smoke-command` (required) | | Shell command run from the repo root with `DEMO_CI=true`. |
| `dapr-runtime-version` | `1.19.2` | Passed to `dapr init --runtime-version`. |
| `dapr-cli-version` | `1.19.1` | Dapr CLI version to install. |
| `aspire-cli-version` | `""` | Exact Aspire CLI version to install, for example `13.6.5`. Empty skips it. |
| `shared-ref` | `v1` | Ref of this repo checked out into `.ci-shared/`. It must match the `uses:` ref whenever a caller pins something other than `@v1`, or the scripts and the workflow come from different versions. |
| `global-json-file` | `global.json` | The `global.json` that pins the .NET SDK. |

On failure it uploads `~/.dapr/logs`, every `.dapr/logs` folder and every `*.log`
file as an artifact named `smoke-logs-<hash>-<attempt>`.

### `notify-scheduled-failure.yml`

No inputs. The calling job needs `permissions: issues: write`. It comments on the
open `ci-scheduled-failure` issue if there is one, otherwise it creates the label
if needed and opens `Scheduled CI failed`, assigned to `marcduiker`.

## Scripts

Available to the smoke command as `.ci-shared/ci/<script>`. All of them use `set -euo pipefail`.

- `wait-for-http.sh <url> <timeout-seconds>`: polls until the URL returns any 2xx.
- `wait-for-workflow.sh <dapr-http-port> <instance-id> <timeout-seconds> [expected-status]`:
  polls the Dapr workflow API until `runtimeStatus` equals the expected status
  (default `COMPLETED`). Fails on `FAILED`, `TERMINATED` or timeout.
- `aspire-run-check.sh <apphost-csproj> <timeout-seconds>`: runs `aspire run` in its own
  process group, waits until every resource is up, then stops it and kills the whole
  group. Needs the Aspire CLI (set `aspire-cli-version`), `jq`, `curl` and the AppHost's
  SDK on a version the CLI can talk to. See [How `aspire-run-check.sh` decides](#how-aspire-run-checksh-decides).

### How `aspire-run-check.sh` decides

It polls `aspire describe --format json` every 3 seconds. It passes when every resource
is in one of these states:

| Resource | Counts as up when |
|---|---|
| Long-running (projects, containers, executables) | `Running`, and `Healthy` if it has health checks. |
| One-shot (init, migration or seed steps) | `Finished` or `Exited` with exit code 0. |
| Declared with `.WithExplicitStart()` | `NotStarted` and never started (no start time). It is left alone. |
| Dapr sidecar (`<name>-dapr-cli`) | `Running`, and daprd answers 2xx on `/v1.0/healthz`. |

At least one resource must have started, so an AppHost whose resources are all
explicit-start doesn't pass.

It fails straight away when:

- a resource is `FailedToStart` or `RuntimeUnhealthy`;
- a resource is `Finished` or `Exited` with a non-zero exit code (or `Exited` with none);
- a Dapr sidecar is `Finished` or `Exited`, whatever the exit code;
- a resource that served endpoints (URLs) in an earlier poll is `Finished` or `Exited`,
  whatever the exit code;
- a Dapr sidecar's log (`aspire logs <name>-dapr-cli`) has `level=fatal` or
  `Failed to init component`.

Otherwise it fails when the timeout runs out. When a resource fails it prints the resource states,
the last log lines of the failing resource and the `aspire run` output.

Rules worth knowing:

- **Explicit start.** `aspire describe` doesn't say whether a resource is explicit-start.
  The check uses the state instead: `NotStarted` with no `startTimestamp`. Resources
  waiting on a dependency are `Waiting`, not `NotStarted`. A resource that waits for
  (`.WaitFor()`) an explicit-start resource stays `Waiting`, so the check times out. Hide
  that resource under `DEMO_CI`.
- **Dapr sidecars.** The CommunityToolkit sidecar resource runs `dapr run`, and Aspire
  reports it `Running` and `Healthy` as soon as that process starts, before daprd has
  loaded its components. So the check also calls daprd's `/v1.0/healthz` on the
  `--dapr-http-port` from the resource's arguments, which only answers 2xx once the
  components have loaded. The log check catches daprd failing while `dapr run` keeps running.
  A component with `ignoreErrors: true` that fails still logs `Failed to init component`
  and fails the check.
- **Exit code 0.** A one-shot resource that exits 0 passes. The trade-off: a long-running
  resource that exits 0 also passes, unless the check saw it serve endpoints first (a
  project with an HTTP endpoint, for example) or it is a Dapr sidecar. Aspire clears a
  resource's URLs once it stops, so a service that exits 0 before the first poll is not
  caught.

## Changes in v1.3

Adds `java-build-test.yml` for the Java demos (Spring Boot and Quarkus). Nothing changes for
the .NET workflows. The self-test has two new jobs: `java` must go green, and `java-broken`
passes only when the build fails on a deliberately wrong assertion
(`ci/selftest-java/expect-broken.sh`).

## Changes in v1.2

`dapr-smoke.yml` retries the Dapr CLI install, `dapr init` and the Aspire CLI install up to
3 times, pausing 15 s and then 30 s between attempts. Before it retries a failed
`dapr init`, it cleans up with `dapr uninstall --all`. A one-off download error no longer
fails the run or opens a "Scheduled CI failed" issue. Inputs and behavior are otherwise
unchanged.

## Changes in v1.1

The interface is unchanged: the same arguments, exit codes, `DEMO_CI` and process-group
cleanup. Callers on `@v1` don't need changes.

- Resources declared with `.WithExplicitStart()` no longer make the check time out.
- A broken Dapr component now fails the check. Before, the sidecar resource looked
  healthy while daprd was still loading components, so the check could pass.
- `Finished` or `Exited` with exit code 0 now counts as up, so one-shot resources work.
  v1 failed every `Exited` resource, such as a container that ran an init step.
- On a failure the output includes the last log lines of the failing resource.

## Using it in a demo repo

1. Copy `ci/templates/ci.yml` to `.github/workflows/ci.yml` and fill in the targets and the smoke matrix.
2. Copy `ci/templates/dependabot.yml` to `.github/dependabot.yml` and list the project folders.
3. Add a `global.json` at the repo root.

For a Java demo, copy `ci/templates/ci-java.yml` and `ci/templates/dependabot-java.yml` instead,
and add a Maven wrapper (`mvn -N wrapper:wrapper`).

## Self-test

`.github/workflows/selftest.yml` calls the workflows against the fixtures in `ci/selftest/`
and `ci/selftest-java/` on every PR that touches `.github/workflows/` or `ci/`.

The .NET fixture is a Dapr workflow app plus an Aspire AppHost with a Dapr sidecar, an
explicit-start resource and two one-shot resources that exit 0 (an executable and a
container). Two jobs run `.ci-shared/ci/aspire-run-check.sh` on that AppHost:

- `smoke-apphost`: the check must pass.
- `smoke-apphost-broken-component`: `ci/selftest/expect-broken-component.sh` sets
  `SELFTEST_BROKEN_COMPONENT=true`, which points the sidecar at
  `ci/selftest/components-broken/`. The check must exit 1 because of the sidecar, not
  time out.

The Java fixture is a Spring Boot app whose test starts daprd, placement and scheduler with
Testcontainers, then saves and reads state. The `java` job must pass. `java-broken` runs
`ci/selftest-java/expect-broken.sh` and passes only when the build fails on a wrong value.

Run the extra scenarios from the Actions tab with `workflow_dispatch`:

- `broken-component`: the smoke run must fail and upload the logs artifact.
- `kill-halfway`: the first smoke run is killed with `timeout`, and a second one must start cleanly.
- `scheduled-failure`: a forced failure that runs the notify workflow.
