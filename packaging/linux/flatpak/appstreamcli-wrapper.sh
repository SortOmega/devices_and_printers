#!/usr/bin/env bash
set -euo pipefail

: "${APPSTREAMCLI_REAL:?APPSTREAMCLI_REAL must point to the system appstreamcli}"

if [[ "${1:-}" == "compose" ]]; then
  shift
  exec "$APPSTREAMCLI_REAL" compose --print-report=full "$@"
fi

exec "$APPSTREAMCLI_REAL" "$@"
