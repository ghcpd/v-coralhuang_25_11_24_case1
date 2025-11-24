#!/usr/bin/env bash
set -euo pipefail

PORT=${PORT:-8000}

if nc -z 0.0.0.0 "$PORT" 2>/dev/null; then
  echo "Server is already listening on port $PORT"
  exit 0
fi

echo "Starting server on 0.0.0.0:$PORT"
nohup python manage.py runserver 0.0.0.0:$PORT >/tmp/django.log 2>&1 &
echo $! > /tmp/django_server.pid

echo "Waiting for server to become healthy..."
for i in {1..15}; do
  if curl -fsS --retry 3 http://127.0.0.1:$PORT/provinces/ >/dev/null 2>&1; then
    echo "Server healthy"
    exit 0
  fi
  sleep 1
done

echo "Server did not become healthy in time. Check /tmp/django.log for more info." >&2
exit 1
