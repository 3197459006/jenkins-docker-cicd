#!/usr/bin/env bash

set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

STATE_DIR="$ROOT_DIR/.deploy"
PREVIOUS_IMAGE_FILE="$STATE_DIR/previous_image"
CURRENT_IMAGE_FILE="$STATE_DIR/current_image"

APP_URL="${APP_URL:-http://127.0.0.1:8135}"

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 IMAGE_TAG" >&2
  echo "Example: $0 ops-web:manual-v2" >&2
  exit 2
fi

NEW_IMAGE="$1"
EXPECTED_VERSION="${NEW_IMAGE##*:}"

cd "$ROOT_DIR"

echo "[INFO] Starting deployment"
echo "[INFO] New image: $NEW_IMAGE"
echo "[INFO] Expected version: $EXPECTED_VERSION"
echo "[INFO] Application URL: $APP_URL"

echo "[INFO] Running project validation"

"$ROOT_DIR/scripts/validate.sh"

if ! docker image inspect "$NEW_IMAGE" >/dev/null 2>&1; then
  echo "[ERROR] New image does not exist locally: $NEW_IMAGE" >&2
  exit 1
fi

echo "[OK] New image exists locally"

if ! DEPLOY_IMAGE="$NEW_IMAGE" \
  docker compose config >/dev/null; then
  echo "[ERROR] Compose configuration is invalid for image: $NEW_IMAGE" >&2
  exit 1
fi

echo "[OK] Compose configuration is valid for the new image"

mkdir -p "$STATE_DIR"

CURRENT_IMAGE="$(
  docker inspect ops-web \
    --format '{{.Config.Image}}' \
    2>/dev/null || true
)"

if [[ -n "$CURRENT_IMAGE" ]]; then
  printf '%s\n' "$CURRENT_IMAGE" \
    > "$PREVIOUS_IMAGE_FILE"

  echo "[INFO] Previous image recorded: $CURRENT_IMAGE"
else
  rm -f "$PREVIOUS_IMAGE_FILE"

  echo "[INFO] No existing container was found"
  echo "[INFO] This is treated as the first deployment"
fi

on_deployment_error() {
  failure_status=$?

  trap - ERR

  echo "[ERROR] Deployment failed with exit code: $failure_status" >&2

  diagnostic_dir="$ROOT_DIR/diagnostics/deploy-failed-$(date +%Y%m%d-%H%M%S)"

  echo "[INFO] Collecting diagnostic information"

  "$ROOT_DIR/scripts/collect-diagnostics.sh" \
    "$diagnostic_dir" || true

  if [[ -s "$PREVIOUS_IMAGE_FILE" ]]; then
    echo "[INFO] Starting automatic rollback"

    if "$ROOT_DIR/scripts/rollback.sh"; then
      echo "[OK] Automatic rollback completed"
    else
      echo "[ERROR] Automatic rollback also failed" >&2
      echo "[ERROR] Manual intervention is required" >&2
    fi
  else
    echo "[WARN] Automatic rollback skipped" >&2
    echo "[WARN] No previous image was recorded" >&2
  fi

  exit "$failure_status"
}

trap on_deployment_error ERR

echo "[INFO] Deploying new image with Docker Compose"

DEPLOY_IMAGE="$NEW_IMAGE" \
  docker compose up -d --force-recreate

echo "[INFO] Verifying deployed service"

"$ROOT_DIR/scripts/smoke-test.sh" \
  "$APP_URL" \
  "$EXPECTED_VERSION"

printf '%s\n' "$NEW_IMAGE" \
  > "$CURRENT_IMAGE_FILE"

trap - ERR

echo "[OK] Current image record updated: $NEW_IMAGE"
echo "[OK] Deployment completed successfully"
