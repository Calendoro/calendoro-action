#!/usr/bin/env bash
# The action's body. Reads CALENDORO_* from the environment and writes to $GITHUB_OUTPUT.
set -euo pipefail

echo "::add-mask::${CALENDORO_API_KEY}"
case "$CALENDORO_API_KEY" in
  *[$'\n\r"\\']*) echo "::error::api-key has characters a token cannot have"; exit 1 ;;
esac
case "$CALENDORO_PATH" in
  /*) ;;
  *) echo "::error::path must start with /"; exit 1 ;;
esac

body_file=$(mktemp)
head_file=$(mktemp)
auth_file=$(mktemp)
trap 'rm -f "$body_file" "$head_file" "$auth_file"' EXIT
# In a curl config file, so the key is not visible in the process list.
printf 'header = "Authorization: Bearer %s"\n' "$CALENDORO_API_KEY" > "$auth_file"

args=(--silent --show-error --max-time 30 --config "$auth_file"
  --request "$CALENDORO_METHOD" --dump-header "$head_file" --output "$body_file" --write-out '%{http_code}'
  --header 'Accept: application/json' --header 'User-Agent: calendoro-github-action/0.1.0')
if [ -n "${CALENDORO_BODY:-}" ]; then
  args+=(--header 'Content-Type: application/json' --data "$CALENDORO_BODY")
fi
if [ -n "${CALENDORO_IDEMPOTENCY_KEY:-}" ]; then
  args+=(--header "Idempotency-Key: $CALENDORO_IDEMPOTENCY_KEY")
fi
# A write without a key may already have taken effect, so it is never repeated.
case "$CALENDORO_METHOD" in
  GET | PUT | DELETE) args+=(--retry 2 --retry-delay 1) ;;
  *) if [ -n "${CALENDORO_IDEMPOTENCY_KEY:-}" ]; then args+=(--retry 2 --retry-delay 1); fi ;;
esac

status=$(curl "${args[@]}" "${CALENDORO_BASE_URL%/}${CALENDORO_PATH}")
request_id=$(tr -d '\r' < "$head_file" | awk -F': ' 'tolower($1)=="x-request-id"{print $2}' | tail -n 1)
delimiter="CALENDORO_$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"
{
  echo "status=$status"
  echo "request-id=$request_id"
  echo "response<<$delimiter"
  cat "$body_file"
  echo
  echo "$delimiter"
} >> "$GITHUB_OUTPUT"

if [ "$status" -ge 400 ] && [ "${CALENDORO_FAIL_ON_ERROR:-true}" = "true" ]; then
  echo "::error::Calendoro answered $status (request $request_id)"
  exit 1
fi
