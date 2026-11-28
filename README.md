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

Checks cli-daemon-spec **2.0** for tools with an HTTP server. They start **real
servers on a free loopback port**, signal them (including `SIGSTOP`), and run
under a throwaway `HOME`. The no-HTTP variant (§5.5) is not covered.

| id | level | rule |
|---|---|---|
| `serve-starts` | MUST | `serve --port P` comes up and answers `/_health` (§1) |
| `serve-loopback-default` | MUST | with no `--host` the kernel shows it bound to 127.0.0.1 (§1) |
| `health-shape` | MUST | `/_health` returns 200 with `ok`, `service` and the serving `pid` (§2) |
| `shutdown-protected` | MUST | `/_shutdown` is optional; no unauthenticated `POST` may stop the server, even on loopback (§3) |
| `serve-sigterm` | MUST | `serve` exits on `SIGTERM` (§1) |
| `daemon-status-stopped` | MUST | `status` prints JSON and exits 3 when stopped (§4) |
| `daemon-stop-noop` | MUST | `stop` with nothing running succeeds (§4) |
| `daemon-start` | MUST | `start` returns once healthy (§4) |
| `daemon-start-idempotent` | MUST | a second `start` leaves the same single process (§4) |
| `daemon-status-running` | MUST | `status` exits 0 when running (§4) |
| `daemon-stop-hung` | MUST | with the daemon suspended, `stop` exits 110 and keeps its record (§4) |
| `daemon-stop` | MUST | `stop` stops it, confirms, and can be repeated (§4) |
| `daemon-stop-refuses-unmanaged` | MUST | a plain `serve` is refused with 110 and left running (§4) |
| `daemon-stale-record` | MUST | a stale PID file gets no process signalled (§5) |
| `daemon-start-port-taken` | MUST | with a foreign listener, `start` exits 100 and records nothing (§4, §5.1) |

`daemon-stale-record` is skipped when no PID file is found under `HOME`, and
`daemon-start-port-taken` without `python3`; a skip passes and says so in its
detail. Black-box checks cannot prove that a shipped `/_shutdown` fails closed
when its token cannot be stored.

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

Linux. The daemon checks use `curl`, `fuser`, `ps` and `ss` (iproute2), and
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
