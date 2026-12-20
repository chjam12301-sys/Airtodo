#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PORT="${PORT:-4173}"
BASE="${TEST_BASE_URL:-http://127.0.0.1:${PORT}}"
SERVER_PID=""

cleanup() {
  if [[ -n "$SERVER_PID" ]]; then
    kill "$SERVER_PID" 2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT

if [[ -z "${TEST_BASE_URL:-}" ]]; then
  python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$ROOT/web-experience" >/tmp/airtodo-e2e-server.log 2>&1 &
  SERVER_PID=$!
  for _ in $(seq 1 30); do
    if curl -fsS "$BASE" >/dev/null 2>&1; then break; fi
    sleep 0.2
  done
fi

export TEST_BASE_URL="$BASE"
cd "$ROOT/e2e"
node test.js
node storage-guard.js