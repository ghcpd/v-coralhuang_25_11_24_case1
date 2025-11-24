#!/bin/bash
# test.sh - Run Django tests and integration tests

set -e

# Use python3 if available, otherwise python
PYTHON="python3"
if ! command -v python3 &> /dev/null; then
    PYTHON="python"
fi

echo "=== Running Unit Tests ==="
$PYTHON manage.py test regions -v 2

echo ""
echo "=== Running Integration Tests ==="

# Set default PORT
PORT="${PORT:-8000}"

# Start server in background
echo "Starting server on port $PORT..."
$PYTHON manage.py runserver 0.0.0.0:$PORT > /tmp/server.log 2>&1 &
SERVER_PID=$!

# Wait for server to be ready
MAX_ATTEMPTS=30
ATTEMPT=0
while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
    if curl -s http://localhost:$PORT/provinces/ > /dev/null 2>&1; then
        echo "Server is ready"
        break
    fi
    ATTEMPT=$((ATTEMPT + 1))
    sleep 1
done

if [ $ATTEMPT -eq $MAX_ATTEMPTS ]; then
    echo "Error: Server did not start"
    kill $SERVER_PID || true
    exit 1
fi

# Function to cleanup on exit
cleanup() {
    echo "Cleaning up..."
    kill $SERVER_PID 2>/dev/null || true
    wait $SERVER_PID 2>/dev/null || true
}
trap cleanup EXIT

# Test 1: GET /provinces/ should return empty list
echo "Test 1: GET /provinces/ (empty list)"
RESPONSE=$(curl -s http://localhost:$PORT/provinces/)
if echo "$RESPONSE" | grep -q '"provinces": \[\]'; then
    echo "✓ Test 1 passed"
else
    echo "✗ Test 1 failed: $RESPONSE"
    exit 1
fi

# Test 2: POST create a province
echo "Test 2: POST create province 'Ontario'"
RESPONSE=$(curl -s -X POST http://localhost:$PORT/provinces/ \
    -H "Content-Type: application/json" \
    -d '{"name":"Ontario"}')
if echo "$RESPONSE" | grep -q '"name": "Ontario"'; then
    PROV_ID=$(echo "$RESPONSE" | grep -o '"id": [0-9]*' | head -1 | grep -o '[0-9]*')
    echo "✓ Test 2 passed (ID: $PROV_ID)"
else
    echo "✗ Test 2 failed: $RESPONSE"
    exit 1
fi

# Test 3: GET /provinces/ should now include Ontario
echo "Test 3: GET /provinces/ should include 'Ontario'"
RESPONSE=$(curl -s http://localhost:$PORT/provinces/)
if echo "$RESPONSE" | grep -q '"name": "Ontario"'; then
    echo "✓ Test 3 passed (cache invalidation works!)"
else
    echo "✗ Test 3 failed: Ontario not found in list"
    echo "Response: $RESPONSE"
    exit 1
fi

# Test 4: POST create another province
echo "Test 4: POST create province 'Quebec'"
RESPONSE=$(curl -s -X POST http://localhost:$PORT/provinces/ \
    -H "Content-Type: application/json" \
    -d '{"name":"Quebec"}')
if echo "$RESPONSE" | grep -q '"name": "Quebec"'; then
    PROV_ID2=$(echo "$RESPONSE" | grep -o '"id": [0-9]*' | head -1 | grep -o '[0-9]*')
    echo "✓ Test 4 passed (ID: $PROV_ID2)"
else
    echo "✗ Test 4 failed: $RESPONSE"
    exit 1
fi

# Test 5: GET /provinces/ should include both
echo "Test 5: GET /provinces/ should include both 'Ontario' and 'Quebec'"
RESPONSE=$(curl -s http://localhost:$PORT/provinces/)
if echo "$RESPONSE" | grep -q '"name": "Ontario"' && echo "$RESPONSE" | grep -q '"name": "Quebec"'; then
    echo "✓ Test 5 passed (both provinces found)"
else
    echo "✗ Test 5 failed"
    echo "Response: $RESPONSE"
    exit 1
fi

# Test 6: PUT update a province
if [ ! -z "$PROV_ID" ]; then
    echo "Test 6: PUT update province $PROV_ID to 'Ontario_Updated'"
    RESPONSE=$(curl -s -X PUT http://localhost:$PORT/provinces/$PROV_ID/ \
        -H "Content-Type: application/json" \
        -d '{"name":"Ontario_Updated"}')
    if echo "$RESPONSE" | grep -q '"name": "Ontario_Updated"'; then
        echo "✓ Test 6 passed"
    else
        echo "✗ Test 6 failed: $RESPONSE"
        exit 1
    fi
    
    # Test 7: GET /provinces/ should reflect the update
    echo "Test 7: GET /provinces/ should show updated name"
    RESPONSE=$(curl -s http://localhost:$PORT/provinces/)
    if echo "$RESPONSE" | grep -q '"name": "Ontario_Updated"' && ! echo "$RESPONSE" | grep -q '"name": "Ontario"' | head -1; then
        echo "✓ Test 7 passed (update reflected immediately)"
    else
        echo "✗ Test 7 failed"
        echo "Response: $RESPONSE"
        exit 1
    fi
fi

# Test 8: DELETE a province
if [ ! -z "$PROV_ID2" ]; then
    echo "Test 8: DELETE province $PROV_ID2"
    RESPONSE=$(curl -s -X DELETE http://localhost:$PORT/provinces/$PROV_ID2/)
    if echo "$RESPONSE" | grep -q '"status": "deleted"'; then
        echo "✓ Test 8 passed"
    else
        echo "✗ Test 8 failed: $RESPONSE"
        exit 1
    fi
    
    # Test 9: GET /provinces/ should not include deleted province
    echo "Test 9: GET /provinces/ should exclude deleted province"
    RESPONSE=$(curl -s http://localhost:$PORT/provinces/)
    if ! echo "$RESPONSE" | grep -q '"name": "Quebec"'; then
        echo "✓ Test 9 passed (deletion reflected immediately)"
    else
        echo "✗ Test 9 failed: Quebec still in list"
        echo "Response: $RESPONSE"
        exit 1
    fi
fi

echo ""
echo "=== All tests passed! ==="
exit 0
