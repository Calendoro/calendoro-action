#!/usr/bin/env bash
# Runs call.sh against a local stub. Needs bash, curl and python3.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
port_file=$(mktemp)
python3 "$here/stub.py" > "$port_file" &
stub=$!
trap 'kill "$stub"; rm -f "$port_file"' EXIT
for _ in $(seq 1 50); do [ -s "$port_file" ] && break; sleep 0.1; done
export CALENDORO_BASE_URL="http://127.0.0.1:$(cat "$port_file")/" CALENDORO_API_KEY=cdo_key

export GITHUB_OUTPUT=$(mktemp)
CALENDORO_METHOD=POST CALENDORO_PATH=/v1/bookings CALENDORO_BODY='{"a":1}' CALENDORO_IDEMPOTENCY_KEY=k1 bash "$here/../call.sh" > /dev/null
grep -q '^status=201$' "$GITHUB_OUTPUT" || { echo "FAIL status"; exit 1; }
grep -q '^request-id=req_stub$' "$GITHUB_OUTPUT" || { echo "FAIL request id"; exit 1; }
grep -q '^{"ok":true}$' "$GITHUB_OUTPUT" || { echo "FAIL response"; exit 1; }

if CALENDORO_METHOD=GET CALENDORO_PATH=/v1/none CALENDORO_BODY= CALENDORO_IDEMPOTENCY_KEY= bash "$here/../call.sh" > /dev/null; then
  echo "FAIL a 404 must fail the step"; exit 1
fi
CALENDORO_FAIL_ON_ERROR=false CALENDORO_METHOD=GET CALENDORO_PATH=/v1/none CALENDORO_BODY= CALENDORO_IDEMPOTENCY_KEY= bash "$here/../call.sh" > /dev/null
if CALENDORO_METHOD=GET CALENDORO_PATH=v1/none bash "$here/../call.sh" > /dev/null; then
  echo "FAIL a path without a slash must be refused"; exit 1
fi
echo "ok github action"
