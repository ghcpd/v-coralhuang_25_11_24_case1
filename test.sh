#!/usr/bin/env bash
set -euo pipefail

PORT=${PORT:-8000}

echo "Running unit tests..."
python manage.py test || (echo "Unit tests failed" && exit 1)

# Ensure server running
if ! nc -z 0.0.0.0 "$PORT" 2>/dev/null; then
  echo "Starting temporary server for integration tests..."
  ./run.sh
  SERVER_STARTED=1
else
  SERVER_STARTED=0
fi

echo "Integration test: create/get/update/delete via HTTP (curl or python fallback)"

HTTP_GET() {
  if command -v curl >/dev/null 2>&1; then
    curl -sS -f -X GET "$1"
  else
    python - <<PY
import sys, requests
resp = requests.get(sys.argv[1])
print(resp.text)
PY
  fi
}

HTTP_POST() {
  if command -v curl >/dev/null 2>&1; then
    curl -sS -f -X POST -H 'Content-Type: application/json' -d "$2" "$1"
  else
    python - <<PY
import sys, requests, json
url = sys.argv[1]
body = json.loads(sys.argv[2])
resp = requests.post(url, json=body)
print(resp.text); sys.exit(0 if resp.ok else 2)
PY
  fi
}

HTTP_PUT() {
  if command -v curl >/dev/null 2>&1; then
    curl -sS -f -X PUT -H 'Content-Type: application/json' -d "$2" "$1"
  else
    python - <<PY
import sys, requests, json
url = sys.argv[1]
body = json.loads(sys.argv[2])
resp = requests.put(url, json=body)
print(resp.text); sys.exit(0 if resp.ok else 2)
PY
  fi
}

HTTP_DELETE() {
  if command -v curl >/dev/null 2>&1; then
    curl -sS -f -X DELETE "$1" -o /dev/null -w "%{http_code}"
  else
    python - <<PY
import sys, requests
resp = requests.delete(sys.argv[1])
print(resp.status_code)
PY
  fi
}

BASE="http://127.0.0.1:$PORT/provinces/"

echo "Check: GET -> should be []"
start_payload=$(HTTP_GET $BASE)
if [ "${start_payload}" != "[]" ]; then
  echo "Expected [] but got: $start_payload"; exit 2
fi

echo "Create province via POST"
created=$(HTTP_POST $BASE '{"name":"IntegrationTest"}')
if [ -z "$created" ]; then echo "Create failed"; exit 2; fi
echo "Created: $created"

echo "GET -> should include IntegrationTest"
after=$(HTTP_GET $BASE)
echo "$after" | grep -q IntegrationTest || (echo "Create not visible in list: $after" && exit 2)

# Extract id for update/delete
ID=$(python - <<PY
import sys, json
arr=json.loads('''$after''')
print(arr[0]['id'])
PY
)

echo "Update via PUT -> rename to IntegrationTest-Updated"
HTTP_PUT "${BASE}${ID}/" '{"name":"IntegrationTest-Updated"}' >/dev/null

after2=$(HTTP_GET $BASE)
echo "$after2" | grep -q IntegrationTest-Updated || (echo "Update not visible: $after2" && exit 2)

echo "Delete via DELETE"
code=$(HTTP_DELETE "${BASE}${ID}/")

if [ "$code" != "204" ] && [ "$code" != "204\n" ]; then
  echo "Delete failed, HTTP code: $code"; exit 2
fi

after3=$(HTTP_GET $BASE)
if [ "${after3}" != "[]" ]; then echo "After delete expected [], got: $after3"; exit 2; fi

echo "Integration HTTP checks passed."

if [ "$SERVER_STARTED" -eq 1 ]; then
  echo "Stopping temporary server"
  kill "$(cat /tmp/django_server.pid)" || true
  rm -f /tmp/django_server.pid
fi

echo "All checks OK!"
