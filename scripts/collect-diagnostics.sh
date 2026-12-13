#!/usr/bin/env bash

set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

DEFAULT_OUTPUT_DIR="$ROOT_DIR/diagnostics/$(date +%Y%m%d-%H%M%S)"
OUTPUT_DIR="${1:-$DEFAULT_OUTPUT_DIR}"

mkdir -p "$OUTPUT_DIR"

cd "$ROOT_DIR"

echo "[INFO] Collecting diagnostic information"
echo "[INFO] Output directory: $OUTPUT_DIR"

{
  echo "collection_time=$(date --iso-8601=seconds)"
  echo "hostname=$(hostname)"
  echo "user=$(whoami)"
  echo "working_directory=$ROOT_DIR"
} > "$OUTPUT_DIR/summary.txt"

docker ps -a \
  > "$OUTPUT_DIR/docker-ps.txt" 2>&1 || true

docker image ls \
  > "$OUTPUT_DIR/docker-images.txt" 2>&1 || true

docker compose ps -a \
  > "$OUTPUT_DIR/compose-ps.txt" 2>&1 || true

docker compose config \
  > "$OUTPUT_DIR/compose-config.txt" 2>&1 || true

docker compose logs \
  --no-color \
  --tail=300 \
  > "$OUTPUT_DIR/compose-logs.txt" 2>&1 || true

docker inspect ops-web \
  > "$OUTPUT_DIR/ops-web-inspect.json" 2>&1 || true

sudo -n ss -lntp \
  > "$OUTPUT_DIR/listening-ports.txt" 2>&1 \
  || ss -lnt \
  > "$OUTPUT_DIR/listening-ports.txt" 2>&1 \
  || true

curl -i \
  --max-time 5 \
  http://127.0.0.1:8135/health \
  > "$OUTPUT_DIR/health-curl.txt" 2>&1 || true

curl -i \
  --max-time 5 \
  http://127.0.0.1:8135/version.json \
  > "$OUTPUT_DIR/version-curl.txt" 2>&1 || true

df -h \
  > "$OUTPUT_DIR/disk.txt" 2>&1 || true

free -h \
  > "$OUTPUT_DIR/memory.txt" 2>&1 || true

uptime \
  > "$OUTPUT_DIR/uptime.txt" 2>&1 || true

echo "[OK] Diagnostic information saved to: $OUTPUT_DIR"#!/usr/bin/env bash

set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

DEFAULT_OUTPUT_DIR="$ROOT_DIR/diagnostics/$(date +%Y%m%d-%H%M%S)"
OUTPUT_DIR="${1:-$DEFAULT_OUTPUT_DIR}"

mkdir -p "$OUTPUT_DIR"

cd "$ROOT_DIR"

echo "[INFO] Collecting diagnostic information"
echo "[INFO] Output directory: $OUTPUT_DIR"

{
  echo "collection_time=$(date --iso-8601=seconds)"
  echo "hostname=$(hostname)"
  echo "user=$(whoami)"
  echo "working_directory=$ROOT_DIR"
} > "$OUTPUT_DIR/summary.txt"

docker ps -a \
  > "$OUTPUT_DIR/docker-ps.txt" 2>&1 || true

docker image ls \
  > "$OUTPUT_DIR/docker-images.txt" 2>&1 || true

docker compose ps -a \
  > "$OUTPUT_DIR/compose-ps.txt" 2>&1 || true

docker compose config \
  > "$OUTPUT_DIR/compose-config.txt" 2>&1 || true

docker compose logs \
  --no-color \
  --tail=300 \
  > "$OUTPUT_DIR/compose-logs.txt" 2>&1 || true

docker inspect ops-web \
  > "$OUTPUT_DIR/ops-web-inspect.json" 2>&1 || true

sudo -n ss -lntp \
  > "$OUTPUT_DIR/listening-ports.txt" 2>&1 \
  || ss -lnt \
  > "$OUTPUT_DIR/listening-ports.txt" 2>&1 \
  || true

curl -i \
  --max-time 5 \
  http://127.0.0.1:8135/health \
  > "$OUTPUT_DIR/health-curl.txt" 2>&1 || true

curl -i \
  --max-time 5 \
  http://127.0.0.1:8135/version.json \
  > "$OUTPUT_DIR/version-curl.txt" 2>&1 || true

df -h \
  > "$OUTPUT_DIR/disk.txt" 2>&1 || true

free -h \
  > "$OUTPUT_DIR/memory.txt" 2>&1 || true

uptime \
  > "$OUTPUT_DIR/uptime.txt" 2>&1 || true

echo "[OK] Diagnostic information saved to: $OUTPUT_DIR"
