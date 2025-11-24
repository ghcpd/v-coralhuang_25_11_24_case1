#!/bin/bash
# run.sh - Start the Django development server

set -e

# Default port
PORT=${PORT:-8000}

echo "========================================="
echo "Starting Django Server on port $PORT"
echo "========================================="

# Check if server is already running
if lsof -Pi :$PORT -sTCP:LISTEN -t >/dev/null 2>&1 ; then
    echo "Server already running on port $PORT"
    echo "PID: $(lsof -Pi :$PORT -sTCP:LISTEN -t)"
else
    # Start server in background
    nohup python manage.py runserver 0.0.0.0:$PORT > server.log 2>&1 &
    SERVER_PID=$!
    echo "Server started with PID: $SERVER_PID"
    
    # Wait for server to be ready
    echo "Waiting for server to be ready..."
    for i in {1..30}; do
        if curl -s http://localhost:$PORT/provinces/ > /dev/null 2>&1; then
            echo "Server is ready!"
            break
        fi
        sleep 1
    done
fi

echo "========================================="
echo "Server running at http://0.0.0.0:$PORT"
echo "========================================="
