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

# Run unit tests
"$PYTHON_BIN" manage.py test

# Start server for integration tests
PID_FILE=".testserver.pid"
LOG_FILE="testserver.log"

nohup "$PYTHON_BIN" manage.py runserver "0.0.0.0:${PORT}" > "$LOG_FILE" 2>&1 &
PID=$!
echo $PID > "$PID_FILE"

echo "Started test server (PID $PID) on port $PORT for integration checks..."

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

MAX_ATTEMPTS=30
ATTEMPT=1
until check_ready; do
  if [ "$ATTEMPT" -ge "$MAX_ATTEMPTS" ]; then
    echo "Test server failed to start. Check $LOG_FILE"
    kill "$PID" || true
    exit 1
  fi
  ATTEMPT=$((ATTEMPT+1))
  sleep 1
 done

echo "Test server ready; running integration flow..."

"$PYTHON_BIN" - <<'PY'
import os, sys, time, uuid
import json
try:
    import requests
except ImportError:
    requests = None

import urllib.request
import urllib.error

PORT = os.environ.get('PORT', '8000')
BASE = f"http://127.0.0.1:{PORT}"


def http(method, path, json_body=None, expected_status=None):
    url = BASE + path
    if requests:
        resp = requests.request(method, url, json=json_body)
        if expected_status and resp.status_code != expected_status:
            raise SystemExit(f"{method} {path} expected {expected_status} got {resp.status_code} body={resp.text}")
        return resp.status_code, resp.json() if resp.text else None
    else:
        data = None
        headers = {'Content-Type': 'application/json'}
        if json_body is not None:
            data = json.dumps(json_body).encode('utf-8')
        req = urllib.request.Request(url, data=data, method=method, headers=headers)
        try:
            with urllib.request.urlopen(req) as resp:
                status = resp.status
                body_text = resp.read().decode('utf-8')
                body = json.loads(body_text) if body_text else None
        except urllib.error.HTTPError as e:
            if expected_status and e.code != expected_status:
                raise SystemExit(f"{method} {path} expected {expected_status} got {e.code} body={e.read().decode('utf-8')}")
            status = e.code
            body_text = e.read().decode('utf-8') if e.fp else ''
            try:
                body = json.loads(body_text) if body_text else None
            except Exception:
                body = body_text
        if expected_status and status != expected_status:
            raise SystemExit(f"{method} {path} expected {expected_status} got {status} body={body}")
        return status, body

name = f"Testland-{uuid.uuid4().hex[:8]}"
updated_name = f"{name}-updated"

# Initial list (no strict emptiness requirement)
status, body = http('GET', '/provinces/', expected_status=200)

# Create
status, body = http('POST', '/provinces/', json_body={'name': name}, expected_status=201)
pid = body['id']

# List includes new item
status, body = http('GET', '/provinces/', expected_status=200)
if not any(p.get('name') == name for p in body):
    raise SystemExit(f"List missing created province: {body}")

# Update
status, body = http('PUT', f'/provinces/{pid}/', json_body={'name': updated_name}, expected_status=200)

status, body = http('GET', '/provinces/', expected_status=200)
if not any(p.get('name') == updated_name for p in body):
  raise SystemExit(f"List missing updated province: {body}")
if any(p.get('name') == name for p in body):
  raise SystemExit(f"Old name still present after update: {body}")

# Delete
status, body = http('DELETE', f'/provinces/{pid}/', expected_status=204)

status, body = http('GET', '/provinces/', expected_status=200)
if any(p.get('name') == updated_name for p in body):
    raise SystemExit(f"Deleted province still present: {body}")

print("Integration flow succeeded")
PY

# Cleanup server
if [ -f "$PID_FILE" ]; then
  PID=$(cat "$PID_FILE")
  if ps -p "$PID" >/dev/null 2>&1; then
    kill "$PID" || true
  fi
  rm -f "$PID_FILE"
fi

echo "All tests passed."
