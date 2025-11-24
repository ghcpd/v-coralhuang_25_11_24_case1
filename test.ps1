# test.ps1 - Run Django tests and integration tests

Write-Host "=== Running Unit Tests ===" -ForegroundColor Green

# Use python3 if available, otherwise python
$PythonCmd = if (Get-Command python3 -ErrorAction SilentlyContinue) { "python3" } else { "python" }

& $PythonCmd manage.py test regions -v 2

if ($LASTEXITCODE -ne 0) {
    Write-Host "Unit tests failed!" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "=== Running Integration Tests ===" -ForegroundColor Green

# Set default PORT
$Port = if ($env:PORT) { $env:PORT } else { 8000 }

# Start server in background
Write-Host "Starting server on port $Port..." -ForegroundColor Cyan
$ServerProcess = Start-Process $PythonCmd -ArgumentList "manage.py", "runserver", "127.0.0.1:$Port" -WindowStyle Hidden -PassThru -RedirectStandardOutput "$PSScriptRoot\server.log" -RedirectStandardError "$PSScriptRoot\server_err.log"

# Wait for server to be ready (increased to 60 attempts = 60 seconds)
$MaxAttempts = 60
$Attempt = 0
$Ready = $false

Write-Host "Waiting for server to be ready (max 60 seconds)..." -ForegroundColor Yellow
while ($Attempt -lt $MaxAttempts -and -not $Ready) {
    $Attempt++
    Start-Sleep -Seconds 1
    try {
        $Response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/provinces/" -TimeoutSec 2 -ErrorAction SilentlyContinue
        if ($Response.StatusCode -eq 200) {
            $Ready = $true
            Write-Host "Server is ready (after $Attempt second(s))" -ForegroundColor Green
        }
    } catch {
        # Still waiting
    }
}

if (-not $Ready) {
    Write-Host "Error: Server did not start after 60 seconds" -ForegroundColor Red
    Write-Host "Server output:" -ForegroundColor Yellow
    Get-Content "$PSScriptRoot\server_err.log" -ErrorAction SilentlyContinue | Write-Host
    Write-Host "Stopping server process..." -ForegroundColor Yellow
    Stop-Process -Id $ServerProcess.Id -Force -ErrorAction SilentlyContinue
    exit 1
}

# Register cleanup
$null = Register-EngineEvent -SourceIdentifier PowerShell.Exiting -Action {
    Write-Host "Cleaning up..." -ForegroundColor Yellow
    Stop-Process -Id $ServerProcess.Id -Force -ErrorAction SilentlyContinue
}

function Test-HTTP {
    param([string]$Method, [string]$Uri, [string]$Body, [string]$TestName)
    
    try {
        if ($Method -eq "GET") {
            $Response = Invoke-WebRequest -Uri $Uri -Method Get -ContentType "application/json" -ErrorAction SilentlyContinue
        } else {
            $Response = Invoke-WebRequest -Uri $Uri -Method $Method -Body $Body -ContentType "application/json" -ErrorAction SilentlyContinue
        }
        return $Response
    } catch {
        Write-Host "�?$TestName failed: $_" -ForegroundColor Red
        return $null
    }
}

# Test 1: GET /provinces/ should return empty list
Write-Host "Test 1: GET /provinces/ (empty list)" -ForegroundColor Cyan
$Response = Test-HTTP -Method GET -Uri "http://127.0.0.1:$Port/provinces/" -TestName "Test 1"
if ($Response -and $Response.Content -match '"provinces": \[\]') {
    Write-Host "�?Test 1 passed" -ForegroundColor Green
} else {
    Write-Host "�?Test 1 failed: $($Response.Content)" -ForegroundColor Red
    Stop-Process -Id $ServerProcess.Id -Force -ErrorAction SilentlyContinue
    exit 1
}

# Test 2: POST create a province
Write-Host "Test 2: POST create province 'Ontario'" -ForegroundColor Cyan
$Response = Test-HTTP -Method POST -Uri "http://127.0.0.1:$Port/provinces/" -Body '{"name":"Ontario"}' -TestName "Test 2"
if ($Response -and $Response.Content -match '"name": "Ontario"') {
    $ProvId = [regex]::Match($Response.Content, '"id": (\d+)').Groups[1].Value
    Write-Host "�?Test 2 passed (ID: $ProvId)" -ForegroundColor Green
} else {
    Write-Host "�?Test 2 failed: $($Response.Content)" -ForegroundColor Red
    Stop-Process -Id $ServerProcess.Id -Force -ErrorAction SilentlyContinue
    exit 1
}

# Test 3: GET /provinces/ should include Ontario
Write-Host "Test 3: GET /provinces/ should include 'Ontario'" -ForegroundColor Cyan
$Response = Test-HTTP -Method GET -Uri "http://127.0.0.1:$Port/provinces/" -TestName "Test 3"
if ($Response -and $Response.Content -match '"name": "Ontario"') {
    Write-Host "�?Test 3 passed (cache invalidation works!)" -ForegroundColor Green
} else {
    Write-Host "�?Test 3 failed: Ontario not found in list" -ForegroundColor Red
    Write-Host "Response: $($Response.Content)" -ForegroundColor Yellow
    Stop-Process -Id $ServerProcess.Id -Force -ErrorAction SilentlyContinue
    exit 1
}

# Test 4: POST create another province
Write-Host "Test 4: POST create province 'Quebec'" -ForegroundColor Cyan
$Response = Test-HTTP -Method POST -Uri "http://127.0.0.1:$Port/provinces/" -Body '{"name":"Quebec"}' -TestName "Test 4"
if ($Response -and $Response.Content -match '"name": "Quebec"') {
    $ProvId2 = [regex]::Match($Response.Content, '"id": (\d+)').Groups[1].Value
    Write-Host "�?Test 4 passed (ID: $ProvId2)" -ForegroundColor Green
} else {
    Write-Host "�?Test 4 failed: $($Response.Content)" -ForegroundColor Red
    Stop-Process -Id $ServerProcess.Id -Force -ErrorAction SilentlyContinue
    exit 1
}

# Test 5: GET /provinces/ should include both
Write-Host "Test 5: GET /provinces/ should include both 'Ontario' and 'Quebec'" -ForegroundColor Cyan
$Response = Test-HTTP -Method GET -Uri "http://127.0.0.1:$Port/provinces/" -TestName "Test 5"
if ($Response -and $Response.Content -match '"name": "Ontario"' -and $Response.Content -match '"name": "Quebec"') {
    Write-Host "�?Test 5 passed (both provinces found)" -ForegroundColor Green
} else {
    Write-Host "�?Test 5 failed" -ForegroundColor Red
    Write-Host "Response: $($Response.Content)" -ForegroundColor Yellow
    Stop-Process -Id $ServerProcess.Id -Force -ErrorAction SilentlyContinue
    exit 1
}

# Test 6: PUT update a province
if ($ProvId) {
    Write-Host "Test 6: PUT update province $ProvId to 'Ontario_Updated'" -ForegroundColor Cyan
    $Response = Test-HTTP -Method PUT -Uri "http://127.0.0.1:$Port/provinces/$ProvId/" -Body '{"name":"Ontario_Updated"}' -TestName "Test 6"
    if ($Response -and $Response.Content -match '"name": "Ontario_Updated"') {
        Write-Host "�?Test 6 passed" -ForegroundColor Green
    } else {
        Write-Host "�?Test 6 failed: $($Response.Content)" -ForegroundColor Red
        Stop-Process -Id $ServerProcess.Id -Force -ErrorAction SilentlyContinue
        exit 1
    }
    
    # Test 7: GET /provinces/ should reflect the update
    Write-Host "Test 7: GET /provinces/ should show updated name" -ForegroundColor Cyan
    $Response = Test-HTTP -Method GET -Uri "http://127.0.0.1:$Port/provinces/" -TestName "Test 7"
    if ($Response -and $Response.Content -match '"name": "Ontario_Updated"' -and $Response.Content -notmatch '"name": "Ontario"[^_]') {
        Write-Host "�?Test 7 passed (update reflected immediately)" -ForegroundColor Green
    } else {
        Write-Host "�?Test 7 failed" -ForegroundColor Red
        Write-Host "Response: $($Response.Content)" -ForegroundColor Yellow
        Stop-Process -Id $ServerProcess.Id -Force -ErrorAction SilentlyContinue
        exit 1
    }
}

# Test 8: DELETE a province
if ($ProvId2) {
    Write-Host "Test 8: DELETE province $ProvId2" -ForegroundColor Cyan
    $Response = Test-HTTP -Method DELETE -Uri "http://127.0.0.1:$Port/provinces/$ProvId2/" -TestName "Test 8"
    if ($Response -and $Response.Content -match '"status": "deleted"') {
        Write-Host "�?Test 8 passed" -ForegroundColor Green
    } else {
        Write-Host "�?Test 8 failed: $($Response.Content)" -ForegroundColor Red
        Stop-Process -Id $ServerProcess.Id -Force -ErrorAction SilentlyContinue
        exit 1
    }
    
    # Test 9: GET /provinces/ should not include deleted province
    Write-Host "Test 9: GET /provinces/ should exclude deleted province" -ForegroundColor Cyan
    $Response = Test-HTTP -Method GET -Uri "http://127.0.0.1:$Port/provinces/" -TestName "Test 9"
    if ($Response -and $Response.Content -notmatch '"name": "Quebec"') {
        Write-Host "�?Test 9 passed (deletion reflected immediately)" -ForegroundColor Green
    } else {
        Write-Host "�?Test 9 failed: Quebec still in list" -ForegroundColor Red
        Write-Host "Response: $($Response.Content)" -ForegroundColor Yellow
        Stop-Process -Id $ServerProcess.Id -Force -ErrorAction SilentlyContinue
        exit 1
    }
}

# Cleanup
Write-Host ""
Stop-Process -Id $ServerProcess.Id -Force -ErrorAction SilentlyContinue

Write-Host "=== All tests passed! ===" -ForegroundColor Green
exit 0
