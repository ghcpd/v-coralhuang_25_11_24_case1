#!/usr/bin/env bash
set -euo pipefail
: ${PORT:=8000}

# Start server in background with nohup and log to server.log
if ss -ltn 'sport = :$PORT' >/dev/null 2>&1; then
  echo "Port $PORT already in use; please stop the running server or choose another port (set PORT env var)."
  exit 1
fi

nohup python manage.py runserver 0.0.0.0:$PORT > server.log 2>&1 &

# Wait up to 15s for server to be healthy
for i in {1..15}; do
  if curl -s "http://127.0.0.1:$PORT/provinces/" >/dev/null 2>&1; then
    echo "Server is up on port $PORT"
    exit 0
  fi
  sleep 1
done

echo "Server failed to start within 15s; check server.log" >&2
exit 1
