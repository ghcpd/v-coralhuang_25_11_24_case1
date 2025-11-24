#!/bin/bash
# run.sh - Start Django development server

set -e

# Set default PORT if not set
PORT="${PORT:-8000}"

echo "=== Starting Django Server on port $PORT ==="

# Use python3 if available, otherwise python
PYTHON="python3"
if ! command -v python3 &> /dev/null; then
    PYTHON="python"
fi

# Check if a server is already running on this port
if lsof -Pi :$PORT -sTCP:LISTEN -t >/dev/null 2>&1; then
    echo "Server already running on port $PORT"
else
    echo "Starting server..."
fi

# Start the server in the foreground
$PYTHON manage.py runserver 0.0.0.0:$PORT
