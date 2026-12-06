# Contributing to Tonik

Thanks for your interest in contributing!

## Prerequisites

- **Dart SDK** 3.13+
- **[FVM](https://fvm.app/)** (recommended) – run `fvm use` to switch to the pinned SDK version
- **[Melos](https://melos.invertase.dev/)** – install with `dart pub global activate melos`

## Setup

```bash
fvm use                        # optional, use pinned SDK
melos bootstrap                # install dependencies for all packages
melos run setup-git-hooks      # enforce Conventional Commit subjects
```

## Common Commands

See `melos.scripts` in the root [pubspec.yaml](pubspec.yaml) for all available commands:

```bash
melos run test                        # all unit tests and both integration backends
melos run generate                    # run build_runner where needed
melos run generate-integration-tests  # regenerate integration test packages
```

Local and CI integration analysis check every generated client, test package,
and the helper package with one parallel worker per CPU, up to eight. Local
runs wait for all analysis to pass before starting tests. Override the worker
count if memory is short:

```bash
INTEGRATION_ANALYSIS_JOBS=2 melos run test
```

The same setting applies to `melos run test-integration-current` and
`melos run test-integration-all`. The CI analysis script accepts the same
override. Each worker resolves a package's dependencies before analyzing it;
failures are collected with their package diagnostics.

Integration setup always recompiles Tonik and freshly generates every client.
It runs up to four generators at once, starting the next whenever a slot becomes
free. The default `TONIK_WORKERS` splits available CPUs between those generators.
An explicit `TONIK_WORKERS` reduces the default number of concurrent generators;
`INTEGRATION_SETUP_JOBS` overrides that number. Nonzero `workerCount` values in
fixture configuration files still take precedence over `TONIK_WORKERS`. Explicit
overrides can exceed the machine's CPU budget, so adjust both limits together:

```bash
INTEGRATION_SETUP_JOBS=2 TONIK_WORKERS=2 melos run generate-integration-tests
bash scripts/test_integration_setup.sh # verify the setup scheduler
```

CI runs all five unit suites on every existing OS/SDK variant and collects
coverage on Linux with stable Dart. Before every push or pull request, run all
unit suites and the complete integration suites on both backends with
`melos run test`.

Complete integration runs use one Dart runner for all packages. It starts one
fresh Imposter JVM per package and runs that package's test files sequentially.
Each file clears the fixture's request store before
using that server; a failed reset fails the file. The runner stops the JVM when
the package ends or the run is cancelled. Fixtures must finish their requests
before completing a test. Individual `dart test` and VS Code runs continue to
start their own servers and need no wrapper or extra setup.

On macOS and Linux, the first Imposter server that starts and stops cleanly
records the classes it loaded in `integration_test/imposter-<id>.jsa`. Later
servers start faster from that archive. It is recorded again whenever Java or
`imposter.jar` changes, and is safe to delete. Imposter needs Java 17 or newer.

Streaming integration tests use Imposter for finite NDJSON, JSONL, JSON-seq, SSE, and
complete response alternatives. A small transport suite checks abort forwarding,
caller-owned clients, and injected errors. Native timing tests use a loopback
fixture with explicit chunk/EOF controls, since Imposter completes each response
at once.

## Architecture

A spec flows through the packages in this order:

| Package | Role |
|---------|------|
| [`tonik_parse`](packages/tonik_parse) | Reads the OpenAPI document and builds the core model |
| [`tonik_core`](packages/tonik_core) | The model of operations, schemas, parameters, and responses |
| [`tonik_generate`](packages/tonik_generate) | Turns the core model into Dart code with `code_builder` |
| [`tonik_util`](packages/tonik_util) | Runtime library that generated clients depend on |
| [`tonik`](packages/tonik) | The CLI: loads the spec and config, then runs parse and generate |

A change to `tonik_generate` or `tonik_util` changes the generated clients.
Regenerate them with `melos run generate-integration-tests` and run the
integration tests for the fixtures it affects.

## Conventions

- Write the test first. Each package keeps its unit tests in its own `test/` directory.
- Build generated code with `code_builder` (`refer`, `Code`, `Block`).
- Add an integration fixture under [`integration_test/`](integration_test) when a change needs a real HTTP round trip.

Non-merge commits must use a [Conventional Commit](https://www.conventionalcommits.org/) subject. The tracked `commit-msg` hook validates subjects after running `melos run setup-git-hooks`. Merge commits are exempt because Melos ignores them when generating changelogs.

```text
feat: add HTTP transport support
fix(tonik_generate): preserve parameter names
feat!: remove the legacy transport API
```

## Pull Requests

1. **Tests** – add or update tests for your changes
2. **Style** – code must be formatted and pass `very_good_analysis` with no infos, as CI checks:
   ```bash
   dart format --output=none --set-exit-if-changed .
   melos exec -- dart analyze --fatal-infos
   ```
3. **Scope** – keep PRs focused; split large changes into smaller PRs

## Questions?

Open an issue or start a discussion on GitHub.
