#!/usr/bin/env bash

set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$ROOT_DIR"

echo "[INFO] Project root: $ROOT_DIR"
echo "[INFO] Starting project validation"

required_commands=(
  docker
  curl
  python3
)

for command_name in "${required_commands[@]}"; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    echo "[ERROR] Required command not found: $command_name" >&2
    exit 1
  fi

  echo "[OK] Command exists: $command_name"
done

if ! docker compose version >/dev/null 2>&1; then
  echo "[ERROR] Docker Compose plugin is unavailable" >&2
  exit 1
fi

echo "[OK] Docker Compose plugin is available"

required_files=(
  Dockerfile
  compose.yaml
  web/index.html
  web/health
  web/version.json
  nginx/default.conf
)

for file in "${required_files[@]}"; do
  if [[ ! -s "$file" ]]; then
    echo "[ERROR] Required file is missing or empty: $file" >&2
    exit 1
  fi

  echo "[OK] File exists and is not empty: $file"
done

if ! grep -qx 'ok' web/health; then
  echo "[ERROR] web/health must contain exactly one line: ok" >&2
  exit 1
fi

echo "[OK] Health check content is valid"

if ! python3 -m json.tool web/version.json >/dev/null 2>&1; then
  echo "[ERROR] web/version.json is not valid JSON" >&2
  exit 1
fi

echo "[OK] Version JSON is valid"

if ! docker compose config >/dev/null; then
  echo "[ERROR] Docker Compose configuration is invalid" >&2
  exit 1
fi

echo "[OK] Docker Compose configuration is valid"
echo "[OK] Project validation completed successfully"
