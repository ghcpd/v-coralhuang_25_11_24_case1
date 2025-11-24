#!/usr/bin/env bash
set -euo pipefail
export PORT=${PORT:-8000}
python manage.py test

# Integration checks
BASE="http://127.0.0.1:${PORT}"

if ! command -v curl >/dev/null 2>&1; then
  echo "curl not available; will skip HTTP checks"
  exit 0
fi

curl -s ${BASE}/provinces/ | grep -q "\[" || exit 2
P=$(curl -s -X POST ${BASE}/provinces/create/ -H "Content-Type: application/json" -d '{"name":"Testland"}') || exit 3
ID=$(echo "$P" | python -c "import sys, json; print(json.load(sys.stdin)['id'])")
curl -s ${BASE}/provinces/ | grep -q "Testland" || exit 4
curl -s -X PUT ${BASE}/provinces/${ID}/ -H "Content-Type: application/json" -d '{"name":"NewName"}'
curl -s ${BASE}/provinces/ | grep -q "NewName" || exit 5
curl -s -X DELETE ${BASE}/provinces/${ID}/
curl -s ${BASE}/provinces/ | grep -q "NewName" && exit 6 || true
echo "Integration checks passed"