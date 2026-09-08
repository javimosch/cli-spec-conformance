#!/usr/bin/env bash
# Build the single native binary.
set -euo pipefail
cd "$(dirname "$0")"

MACHIN="${MACHIN:-machin}"
command -v "$MACHIN" >/dev/null 2>&1 || { echo "error: '$MACHIN' not found (curl -fsSL https://raw.githubusercontent.com/javimosch/machin/main/install.sh | sh)" >&2; exit 1; }

"$MACHIN" encode src/*.src > app.mfl
"$MACHIN" build app.mfl -o cli-spec-conformance

echo "built ./cli-spec-conformance ($(stat -c%s cli-spec-conformance) bytes)"
