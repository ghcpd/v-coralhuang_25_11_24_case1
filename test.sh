#!/bin/bash
# test.sh - Run Django tests and integration tests

set -e

PORT=${PORT:-8000}
BASE_URL="http://localhost:$PORT"

echo "========================================="
echo "Running Province Cache Tests"
echo "========================================="

# Run Django unit tests
echo "Running unit tests..."
python manage.py test regions

echo ""
echo "========================================="
echo "Running Integration Tests"
echo "========================================="

# Ensure server is running
echo "Checking if server is running..."
if ! curl -s $BASE_URL/provinces/ > /dev/null 2>&1; then
    echo "Server not running. Starting server..."
    bash run.sh
    sleep 5
fi

# Test 1: GET provinces list (should be empty or have existing data)
echo ""
echo "Test 1: GET /provinces/ (Initial list)"
RESPONSE=$(curl -s -w "\n%{http_code}" $BASE_URL/provinces/)
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" != "200" ]; then
    echo "FAILED: Expected 200, got $HTTP_CODE"
    exit 1
fi
echo "PASSED: GET /provinces/ returned 200"
echo "Response: $BODY"

# Test 2: CREATE a new province
echo ""
echo "Test 2: POST /provinces/create/ (Create province)"
RESPONSE=$(curl -s -w "\n%{http_code}" -X POST $BASE_URL/provinces/create/ \
    -H "Content-Type: application/json" \
    -d '{"name": "TestProvince"}')
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" != "201" ]; then
    echo "FAILED: Expected 201, got $HTTP_CODE"
    echo "Response: $BODY"
    exit 1
fi

PROVINCE_ID=$(echo "$BODY" | grep -o '"id":[0-9]*' | grep -o '[0-9]*')
echo "PASSED: Created province with ID: $PROVINCE_ID"
echo "Response: $BODY"

# Test 3: Verify the province appears in the list immediately
echo ""
echo "Test 3: GET /provinces/ (Verify new province appears)"
RESPONSE=$(curl -s -w "\n%{http_code}" $BASE_URL/provinces/)
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" != "200" ]; then
    echo "FAILED: Expected 200, got $HTTP_CODE"
    exit 1
fi

if ! echo "$BODY" | grep -q "TestProvince"; then
    echo "FAILED: TestProvince not found in list"
    echo "Response: $BODY"
    exit 1
fi
echo "PASSED: TestProvince found in list immediately after creation"
echo "Response: $BODY"

# Test 4: UPDATE the province
echo ""
echo "Test 4: PUT /provinces/$PROVINCE_ID/ (Update province)"
RESPONSE=$(curl -s -w "\n%{http_code}" -X PUT $BASE_URL/provinces/$PROVINCE_ID/ \
    -H "Content-Type: application/json" \
    -d '{"name": "UpdatedProvince"}')
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" != "200" ]; then
    echo "FAILED: Expected 200, got $HTTP_CODE"
    echo "Response: $BODY"
    exit 1
fi
echo "PASSED: Updated province"
echo "Response: $BODY"

# Test 5: Verify the updated name appears immediately
echo ""
echo "Test 5: GET /provinces/ (Verify updated name)"
RESPONSE=$(curl -s -w "\n%{http_code}" $BASE_URL/provinces/)
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" != "200" ]; then
    echo "FAILED: Expected 200, got $HTTP_CODE"
    exit 1
fi

if ! echo "$BODY" | grep -q "UpdatedProvince"; then
    echo "FAILED: UpdatedProvince not found in list"
    echo "Response: $BODY"
    exit 1
fi

if echo "$BODY" | grep -q "TestProvince"; then
    echo "FAILED: Old name (TestProvince) still in list"
    echo "Response: $BODY"
    exit 1
fi
echo "PASSED: UpdatedProvince found in list immediately after update"
echo "Response: $BODY"

# Test 6: DELETE the province
echo ""
echo "Test 6: DELETE /provinces/$PROVINCE_ID/delete/ (Delete province)"
RESPONSE=$(curl -s -w "\n%{http_code}" -X DELETE $BASE_URL/provinces/$PROVINCE_ID/delete/)
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" != "200" ]; then
    echo "FAILED: Expected 200, got $HTTP_CODE"
    echo "Response: $BODY"
    exit 1
fi
echo "PASSED: Deleted province"
echo "Response: $BODY"

# Test 7: Verify the province is removed from list immediately
echo ""
echo "Test 7: GET /provinces/ (Verify deletion)"
RESPONSE=$(curl -s -w "\n%{http_code}" $BASE_URL/provinces/)
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" != "200" ]; then
    echo "FAILED: Expected 200, got $HTTP_CODE"
    exit 1
fi

if echo "$BODY" | grep -q "UpdatedProvince"; then
    echo "FAILED: UpdatedProvince still found in list after deletion"
    echo "Response: $BODY"
    exit 1
fi
echo "PASSED: Province removed from list immediately after deletion"
echo "Response: $BODY"

echo ""
echo "========================================="
echo "All tests passed successfully!"
echo "========================================="
