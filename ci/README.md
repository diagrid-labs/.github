# CI for the .NET Dapr demos

Reusable workflows and helper scripts for the demo repos. Each demo has a small
`.github/workflows/ci.yml` that calls them, so a fix lands in one place.

Callers pin to a tag (`@v1`), never `@main`.

## Reusable workflows

| Workflow | Purpose |
|---|---|
| `dotnet-build-test.yml` | Restore, build in Release and run unit tests. Uploads the `.trx` results. |
| `dapr-smoke.yml` | Installs Dapr (and optionally the Aspire CLI) and runs a smoke command from the repo root. |
| `notify-scheduled-failure.yml` | Opens or updates a `Scheduled CI failed` issue when the weekly run fails. |

### `dotnet-build-test.yml` inputs

| Input | Default | Meaning |
|---|---|---|
| `build-targets` (required) | | Newline-separated `.sln`, `.slnx` or `.csproj` paths. |
| `test-projects` | `""` | Newline-separated test project paths. Empty skips tests. |
| `global-json-file` | `global.json` | The `global.json` that pins the .NET SDK, relative to the repo root. |
| `working-directory` | `.` | Folder the dotnet commands run in. Target paths are relative to it. The runner has a newer .NET SDK preinstalled, so the `global.json` must be in this folder or above it, or the pinned SDK isn't used. |

xUnit v3 test projects on the .NET 10 SDK need the Microsoft.Testing.Platform
runner. Opt in with this in `global.json`:

```json
{ "test": { "runner": "Microsoft.Testing.Platform" } }
```

The workflow detects that setting and runs `dotnet test --project ... --report-xunit-trx`.
Without it, it runs `dotnet test ... --logger trx`.

### `dapr-smoke.yml` inputs

| Input | Default | Meaning |
|---|---|---|
| `smoke-command` (required) | | Shell command run from the repo root with `DEMO_CI=true`. |
| `dapr-runtime-version` | `1.19.2` | Passed to `dapr init --runtime-version`. |
| `dapr-cli-version` | `1.19.1` | Dapr CLI version to install. |
| `aspire-cli-version` | `""` | Exact Aspire CLI version to install, for example `13.6.5`. Empty skips it. |
| `shared-ref` | `v1` | Ref of this repo checked out into `.ci-shared/`. |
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
- `aspire-run-check.sh <apphost-csproj> <timeout-seconds>`: runs `aspire run`, waits
  until every resource is running and healthy, then stops it. Needs the Aspire CLI
  (set `aspire-cli-version`) and the AppHost's SDK on a version the CLI can talk to.

## Using it in a demo repo

1. Copy `ci/templates/ci.yml` to `.github/workflows/ci.yml` and fill in the targets and the smoke matrix.
2. Copy `ci/templates/dependabot.yml` to `.github/dependabot.yml` and list the project folders.
3. Add a `global.json` at the repo root.

## Self-test

`.github/workflows/selftest.yml` calls the three workflows against the fixture in
`ci/selftest/` on every PR that touches `.github/workflows/` or `ci/`. Run the
extra scenarios from the Actions tab with `workflow_dispatch`:

- `broken-component`: the smoke run must fail and upload the logs artifact.
- `kill-halfway`: the first smoke run is killed with `timeout`, and a second one must start cleanly.
- `scheduled-failure`: a forced failure that runs the notify workflow.
