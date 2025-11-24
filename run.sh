#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="provinces_project"
PORT=${PORT:-8000}
PYTHON_BIN=${PYTHON_BIN:-python}
if ! command -v "$PYTHON_BIN" >/dev/null 2>&1; then
  if command -v python3 >/dev/null 2>&1; then
    PYTHON_BIN=python3
  fi
fi

cd "$PROJECT_DIR"
PID_FILE=".server.pid"
LOG_FILE="server.log"

# Check if server already running
if [ -f "$PID_FILE" ]; then
  PID=$(cat "$PID_FILE")
  if ps -p "$PID" >/dev/null 2>&1; then
    echo "Django server already running (PID $PID)"
    exit 0
  else
    rm -f "$PID_FILE"
  fi
fi

nohup "$PYTHON_BIN" manage.py runserver "0.0.0.0:${PORT}" > "$LOG_FILE" 2>&1 &
PID=$!
echo $PID > "$PID_FILE"

echo "Starting server (PID $PID) on port $PORT..."

# Wait for server to be ready
MAX_ATTEMPTS=30
ATTEMPT=1
has_curl=1
if ! command -v curl >/dev/null 2>&1; then
  has_curl=0
fi

check_ready() {
  local url="http://127.0.0.1:${PORT}/provinces/"
  if [ "$has_curl" -eq 1 ]; then
    curl -s "$url" >/dev/null 2>&1 && return 0
    return 1
  else
    "$PYTHON_BIN" - <<'PY'
import sys, urllib.request
url = sys.argv[1]
try:
    with urllib.request.urlopen(url) as resp:
        sys.exit(0 if resp.status < 500 else 1)
except Exception:
    sys.exit(1)
PY
  fi
}

until check_ready; do
  if [ "$ATTEMPT" -ge "$MAX_ATTEMPTS" ]; then
    echo "Server did not become ready in time. Check $LOG_FILE"
    kill "$PID" || true
    exit 1
  fi
  ATTEMPT=$((ATTEMPT+1))
  sleep 1
 done

echo "Server is ready at http://127.0.0.1:${PORT}/provinces/"
