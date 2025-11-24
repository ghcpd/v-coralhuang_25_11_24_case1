# test.ps1 - Run Django tests and integration tests

$ErrorActionPreference = "Stop"

if (-not $env:PORT) {
    $env:PORT = "8000"
}

$BASE_URL = "http://localhost:$env:PORT"

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "Running Province Cache Tests" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan

# Run Django unit tests
Write-Host "Running unit tests..." -ForegroundColor Yellow
python manage.py test regions

if ($LASTEXITCODE -ne 0) {
    Write-Host "Unit tests failed!" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "Running Integration Tests" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan

# Ensure server is running
Write-Host "Checking if server is running..." -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "$BASE_URL/provinces/" -TimeoutSec 2 -ErrorAction Stop
} catch {
    Write-Host "Server not running. Please start the server first with ./run.ps1" -ForegroundColor Red
    exit 1
}

# Test 1: GET provinces list
Write-Host ""
Write-Host "Test 1: GET /provinces/ (Initial list)" -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "$BASE_URL/provinces/" -Method Get
    if ($response.StatusCode -ne 200) {
        Write-Host "FAILED: Expected 200, got $($response.StatusCode)" -ForegroundColor Red
        exit 1
    }
    Write-Host "PASSED: GET /provinces/ returned 200" -ForegroundColor Green
    Write-Host "Response: $($response.Content)" -ForegroundColor Gray
} catch {
    Write-Host "FAILED: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Test 2: CREATE a new province
Write-Host ""
Write-Host "Test 2: POST /provinces/create/ (Create province)" -ForegroundColor Yellow
try {
    $body = @{ name = "TestProvince" } | ConvertTo-Json
    $response = Invoke-WebRequest -Uri "$BASE_URL/provinces/create/" -Method Post -Body $body -ContentType "application/json"
    
    if ($response.StatusCode -ne 201) {
        Write-Host "FAILED: Expected 201, got $($response.StatusCode)" -ForegroundColor Red
        Write-Host "Response: $($response.Content)" -ForegroundColor Gray
        exit 1
    }
    
    $data = $response.Content | ConvertFrom-Json
    $provinceId = $data.id
    Write-Host "PASSED: Created province with ID: $provinceId" -ForegroundColor Green
    Write-Host "Response: $($response.Content)" -ForegroundColor Gray
} catch {
    Write-Host "FAILED: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Test 3: Verify the province appears in the list immediately
Write-Host ""
Write-Host "Test 3: GET /provinces/ (Verify new province appears)" -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "$BASE_URL/provinces/" -Method Get
    if ($response.StatusCode -ne 200) {
        Write-Host "FAILED: Expected 200, got $($response.StatusCode)" -ForegroundColor Red
        exit 1
    }
    
    if ($response.Content -notmatch "TestProvince") {
        Write-Host "FAILED: TestProvince not found in list" -ForegroundColor Red
        Write-Host "Response: $($response.Content)" -ForegroundColor Gray
        exit 1
    }
    Write-Host "PASSED: TestProvince found in list immediately after creation" -ForegroundColor Green
    Write-Host "Response: $($response.Content)" -ForegroundColor Gray
} catch {
    Write-Host "FAILED: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Test 4: UPDATE the province
Write-Host ""
Write-Host "Test 4: PUT /provinces/$provinceId/ (Update province)" -ForegroundColor Yellow
try {
    $body = @{ name = "UpdatedProvince" } | ConvertTo-Json
    $response = Invoke-WebRequest -Uri "$BASE_URL/provinces/$provinceId/" -Method Put -Body $body -ContentType "application/json"
    
    if ($response.StatusCode -ne 200) {
        Write-Host "FAILED: Expected 200, got $($response.StatusCode)" -ForegroundColor Red
        Write-Host "Response: $($response.Content)" -ForegroundColor Gray
        exit 1
    }
    Write-Host "PASSED: Updated province" -ForegroundColor Green
    Write-Host "Response: $($response.Content)" -ForegroundColor Gray
} catch {
    Write-Host "FAILED: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Test 5: Verify the updated name appears immediately
Write-Host ""
Write-Host "Test 5: GET /provinces/ (Verify updated name)" -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "$BASE_URL/provinces/" -Method Get
    if ($response.StatusCode -ne 200) {
        Write-Host "FAILED: Expected 200, got $($response.StatusCode)" -ForegroundColor Red
        exit 1
    }
    
    if ($response.Content -notmatch "UpdatedProvince") {
        Write-Host "FAILED: UpdatedProvince not found in list" -ForegroundColor Red
        Write-Host "Response: $($response.Content)" -ForegroundColor Gray
        exit 1
    }
    
    if ($response.Content -match "TestProvince") {
        Write-Host "FAILED: Old name (TestProvince) still in list" -ForegroundColor Red
        Write-Host "Response: $($response.Content)" -ForegroundColor Gray
        exit 1
    }
    Write-Host "PASSED: UpdatedProvince found in list immediately after update" -ForegroundColor Green
    Write-Host "Response: $($response.Content)" -ForegroundColor Gray
} catch {
    Write-Host "FAILED: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Test 6: DELETE the province
Write-Host ""
Write-Host "Test 6: DELETE /provinces/$provinceId/delete/ (Delete province)" -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "$BASE_URL/provinces/$provinceId/delete/" -Method Delete
    
    if ($response.StatusCode -ne 200) {
        Write-Host "FAILED: Expected 200, got $($response.StatusCode)" -ForegroundColor Red
        Write-Host "Response: $($response.Content)" -ForegroundColor Gray
        exit 1
    }
    Write-Host "PASSED: Deleted province" -ForegroundColor Green
    Write-Host "Response: $($response.Content)" -ForegroundColor Gray
} catch {
    Write-Host "FAILED: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Test 7: Verify the province is removed from list immediately
Write-Host ""
Write-Host "Test 7: GET /provinces/ (Verify deletion)" -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "$BASE_URL/provinces/" -Method Get
    if ($response.StatusCode -ne 200) {
        Write-Host "FAILED: Expected 200, got $($response.StatusCode)" -ForegroundColor Red
        exit 1
    }
    
    if ($response.Content -match "UpdatedProvince") {
        Write-Host "FAILED: UpdatedProvince still found in list after deletion" -ForegroundColor Red
        Write-Host "Response: $($response.Content)" -ForegroundColor Gray
        exit 1
    }
    Write-Host "PASSED: Province removed from list immediately after deletion" -ForegroundColor Green
    Write-Host "Response: $($response.Content)" -ForegroundColor Gray
} catch {
    Write-Host "FAILED: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "=========================================" -ForegroundColor Green
Write-Host "All tests passed successfully!" -ForegroundColor Green
Write-Host "=========================================" -ForegroundColor Green
