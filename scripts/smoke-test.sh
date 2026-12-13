#!/usr/bin/env bash

set -Eeuo pipefail

BASE_URL="${1:-http://127.0.0.1:8135}"
EXPECTED_VERSION="${2:-}"

MAX_ATTEMPTS="${MAX_ATTEMPTS:-20}"
RETRY_INTERVAL="${RETRY_INTERVAL:-2}"

BASE_URL="${BASE_URL%/}"

echo "[INFO] Starting smoke test"
echo "[INFO] Base URL: $BASE_URL"
echo "[INFO] Maximum attempts: $MAX_ATTEMPTS"
echo "[INFO] Retry interval: ${RETRY_INTERVAL}s"

health_passed=false

for ((attempt = 1; attempt <= MAX_ATTEMPTS; attempt++)); do
  echo "[INFO] Health check attempt: $attempt/$MAX_ATTEMPTS"

  if body="$(curl -fsS --max-time 3 "$BASE_URL/health")"; then
    if [[ "$body" == "ok" ]]; then
      echo "[OK] Health check passed"
      health_passed=true
      break
    fi

    echo "[WARN] Health endpoint returned unexpected content: $body" >&2
  else
    echo "[WARN] Unable to obtain a successful health response" >&2
  fi

  if (( attempt < MAX_ATTEMPTS )); then
    sleep "$RETRY_INTERVAL"
  fi
done

if [[ "$health_passed" != "true" ]]; then
  echo "[ERROR] Health check failed after $MAX_ATTEMPTS attempts" >&2
  exit 1
fi

if ! version_body="$(curl -fsS --max-time 3 "$BASE_URL/version.json")"; then
  echo "[ERROR] Unable to read version information" >&2
  exit 1
fi

echo "[INFO] Version response:"
echo "$version_body"

if [[ -n "$EXPECTED_VERSION" ]]; then
  if ! grep -qF -- "$EXPECTED_VERSION" <<< "$version_body"; then
    echo "[ERROR] Expected version was not found: $EXPECTED_VERSION" >&2
    exit 1
  fi

  echo "[OK] Expected version was found: $EXPECTED_VERSION"
else
  echo "[INFO] No expected version was provided; version comparison skipped"
fi

echo "[OK] Smoke test completed successfully"
