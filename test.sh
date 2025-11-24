#!/usr/bin/env bash
set -euo pipefail
: ${PORT:=8000}

# Ensure server is running (if not start it)
if ! curl -s "http://127.0.0.1:$PORT/provinces/" >/dev/null 2>&1; then
  echo "Starting server on port $PORT"
  ./run.sh &
  sleep 2
fi

# Run Django unit tests first
python manage.py test || { echo 'Unit tests failed' >&2; exit 1; }

# Integration test flow using curl or python fallback
function do_request() {
  if command -v curl >/dev/null 2>&1; then
    curl -s -D - -X "$1" -H 'Content-Type: application/json' -d "$3" "$2"
  else
    python - <<PY
import sys, json
import urllib.request
req = urllib.request.Request('$2', data=bytes('$3', 'utf-8'), method='$1')
req.add_header('Content-Type','application/json')
try:
    with urllib.request.urlopen(req) as r:
        print(r.status)
        print(r.read().decode())
except Exception as e:
    print('ERROR', e)
    sys.exit(2)
PY
  fi
}

# 1. GET empty list
echo 'GET initial provinces'
HTTPGET=$(curl -s -w '%{http_code}' -o /tmp/get_out.txt "http://127.0.0.1:$PORT/provinces/")
if [ "${HTTPGET}" != "200" ]; then
  echo 'GET /provinces/ failed' >&2
  exit 2
fi

# 2. POST create
echo 'Create province'
CREATERESP=$(curl -s -X POST -H 'Content-Type: application/json' -d '{"name":"Testland"}' "http://127.0.0.1:$PORT/provinces/create/")
CREATED_ID=$(echo "$CREATERESP" | python -c "import sys, json; print(json.load(sys.stdin).get('id'))")
CREATED_NAME=$(echo "$CREATERESP" | python -c "import sys, json; print(json.load(sys.stdin).get('name'))")
if [ "$CREATED_NAME" != "Testland" ]; then
  echo 'Create returned wrong name' >&2
  exit 3
fi

# 3. GET list contains created
echo 'GET list to confirm create'
LIST=$(curl -s "http://127.0.0.1:$PORT/provinces/")
if ! echo "$LIST" | grep -q Testland; then
  echo 'Created province not in list' >&2
  echo "$LIST"
  exit 4
fi

# 4. PUT update
echo 'Updating province name'
curl -s -X PUT -H 'Content-Type: application/json' -d '{"name":"NewName"}' "http://127.0.0.1:$PORT/provinces/$CREATED_ID/update/" > /tmp/put_out.txt
if ! grep -q NewName /tmp/put_out.txt; then
  echo 'Update failed' >&2
  cat /tmp/put_out.txt
  exit 5
fi

# 5. GET list confirms updated name
echo 'GET list to confirm update'
LIST2=$(curl -s "http://127.0.0.1:$PORT/provinces/")
if ! echo "$LIST2" | grep -q NewName; then
  echo 'Updated name not in list' >&2
  exit 6
fi

# 6. DELETE
echo 'Deleting province'
curl -s -X DELETE "http://127.0.0.1:$PORT/provinces/$CREATED_ID/delete/"

# 7. GET list confirm absence
echo 'Confirm delete in list'
LIST3=$(curl -s "http://127.0.0.1:$PORT/provinces/")
if echo "$LIST3" | grep -q NewName; then
  echo 'Delete did not remove province' >&2
  exit 7
fi

echo 'Integration tests passed'
