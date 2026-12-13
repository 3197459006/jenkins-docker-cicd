#!/usr/bin/env bash

set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

STATE_DIR="$ROOT_DIR/.deploy"
PREVIOUS_IMAGE_FILE="$STATE_DIR/previous_image"
CURRENT_IMAGE_FILE="$STATE_DIR/current_image"

APP_URL="${APP_URL:-http://127.0.0.1:8135}"

cd "$ROOT_DIR"

echo "[INFO] Starting rollback"

if [[ ! -s "$PREVIOUS_IMAGE_FILE" ]]; then
  echo "[ERROR] Previous image record is missing or empty: $PREVIOUS_IMAGE_FILE" >&2
  exit 1
fi

read -r PREVIOUS_IMAGE < "$PREVIOUS_IMAGE_FILE"

if [[ -z "$PREVIOUS_IMAGE" ]]; then
  echo "[ERROR] Previous image value is empty" >&2
  exit 1
fi

echo "[INFO] Previous image: $PREVIOUS_IMAGE"

if ! docker image inspect "$PREVIOUS_IMAGE" >/dev/null 2>&1; then
  echo "[ERROR] Previous image does not exist locally: $PREVIOUS_IMAGE" >&2
  exit 1
fi

echo "[OK] Previous image exists locally"

EXPECTED_VERSION="${PREVIOUS_IMAGE##*:}"

echo "[INFO] Recreating service with previous image"

if ! DEPLOY_IMAGE="$PREVIOUS_IMAGE" \
  docker compose up -d --force-recreate; then
  echo "[ERROR] Docker Compose failed to recreate the service" >&2
  exit 1
fi

echo "[INFO] Verifying rolled-back service"

if ! "$ROOT_DIR/scripts/smoke-test.sh" \
  "$APP_URL" \
  "$EXPECTED_VERSION"; then
  echo "[ERROR] Rolled-back service failed the smoke test" >&2
  exit 1
fi

printf '%s\n' "$PREVIOUS_IMAGE" \
  > "$CURRENT_IMAGE_FILE"

echo "[OK] Current image record updated: $PREVIOUS_IMAGE"
echo "[OK] Rollback completed successfully"
