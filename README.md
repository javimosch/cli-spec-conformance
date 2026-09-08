# cli-spec-conformance

A validator for the [agent-first CLI spec family](https://cli-specs.intrane.fr).

Point it at any CLI binary — in any language — and it asserts the MUST/SHOULD
rules of `cli-output-spec`, `cli-guide-spec` and `cli-daemon-spec` by **running
the tool**, not by reading its source.

```bash
$ cli-spec-conformance check ./mytool
  [pass] cli-output-spec/help-json-exit (MUST)
  [FAIL] cli-output-spec/unknown-command-exit (MUST) — exit 1 — expected 80-89 for an unknown command
  [FAIL] cli-guide-spec/guide-json (MUST) — `guide` stdout is not JSON: mytool - a CLI
  …
$ echo $?
90
```

The full report is JSON on stdout; the per-check lines above go to stderr. Exit
`0` means every MUST held.

## Why

The specs are conventions with a PROTOCOL.md. A convention that cannot be
mechanically checked gets read once and drifts. This turns each spec's
conformance summary into a test you can put in CI — and gives a tool an honest
badge instead of a claim.

## Install

A single static binary, ~80 KB, no runtime:

```bash
./build.sh            # needs the machin compiler + a C compiler
```

Get machin: `curl -fsSL https://raw.githubusercontent.com/javimosch/machin/main/install.sh | sh`

## Usage

```
cli-spec-conformance check <path> [--specs output,guide,daemon] [--tool-name N]
cli-spec-conformance guide [--human]
cli-spec-conformance help-json
cli-spec-conformance version [--json]
```

`--specs` selects which specs to assert. Omit `daemon` for a CLI with no
embedded HTTP server.

## What it checks

### cli-output-spec

| id | level | rule |
|---|---|---|
| `help-json-exit` | MUST | `help-json` exits 0 (§4) |
| `help-json-parseable` | MUST | its stdout is JSON (§4) |
| `help-json-commands` | MUST | the catalog lists commands (§4) |
| `help-json-exit-codes` | SHOULD | the catalog carries the exit-code map (§4) |
| `stdout-no-ansi` | MUST | no ANSI escapes on stdout (§1) |
| `unknown-command-exit` | MUST | an unknown command exits 80-89 (§2) |
| `error-typed` | MUST | it emits a JSON error body (§3) |
| `error-fields` | MUST | that body has code/type/message/recoverable (§3) |
| `error-suggestions` | SHOULD | …and suggestions (§3) |
| `error-code-matches-exit` | MUST | `.error.code` equals the exit status (§2) |
| `stdout-carries-result` | MUST | the answer appears on stdout, not only stderr (§1) |
| `json-flag` | SHOULD | `--json` produces JSON (§5) |

### cli-guide-spec

| id | level | rule |
|---|---|---|
| `guide-exit` | MUST | `guide` exits 0 (§2) |
| `guide-json` | MUST | its stdout is JSON (§1) |
| `guide-body` | MUST | the agent-skill keys, or the markdown flavor (§1) |
| `guide-version` | SHOULD | the guide carries the tool version (§4) |
| `guide-embedded` | MUST | it still works with the network blocked (§2) |
| `guide-human` | SHOULD | `--human` renders markdown (§2) |
| `guide-advertised` | SHOULD | `guide` appears in the catalog (§2) |

`guide-embedded` re-runs `guide` behind a dead proxy. A guide that fetches a URL
at runtime fails — which is exactly the rule.

### cli-daemon-spec

These start a **real server on a free loopback port** and talk to it.

| id | level | rule |
|---|---|---|
| `serve-starts` | MUST | `serve --port P` comes up and answers `/_health` (§1) |
| `serve-loopback-default` | MUST | with no `--host` the kernel shows it bound to 127.0.0.1 (§1) |
| `health-shape` | MUST | `/_health` returns 200 `{ok,service,pid}` (§2) |
| `shutdown` | MUST | `POST /_shutdown` answers 200 `{stopping}` then exits (§3) |
| `daemon-status-json` | SHOULD | `daemon status` prints JSON (§4) |
| `daemon-stop-noop` | MUST | `daemon stop` on a stopped daemon is a no-op success (§4) |
| `daemon-start` | MUST | `daemon start` returns once healthy (§4) |
| `daemon-start-idempotent` | MUST | a second `start` does not race a second listener onto the port (§4) |
| `daemon-stop` | MUST | `daemon stop` actually stops it (§4) |

## In CI

```yaml
- name: Spec conformance
  run: |
    curl -fsSL -o cli-spec-conformance \
      https://github.com/javimosch/cli-spec-conformance/releases/latest/download/cli-spec-conformance-linux-amd64
    chmod +x cli-spec-conformance
    ./cli-spec-conformance check ./mytool --specs output,guide
```

## Requirements

Linux. The daemon checks read the kernel listen table via `ss` (iproute2), and
progress lines reach stderr through `/proc/$PPID/fd/2`.

## Exit codes

| code | meaning |
|---|---|
| 0 | conformant — every MUST held |
| 80 | missing argument, or `--specs` selected nothing |
| 85 | unknown command |
| 90 | non-conformant, or the tool under test is not executable |

## License

MIT
