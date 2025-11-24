# run.ps1 - Start the Django development server

$ErrorActionPreference = "Stop"

# Default port
if (-not $env:PORT) {
    $env:PORT = "8000"
}

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "Starting Django Server on port $env:PORT" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan

# Check if server is already running
$existingProcess = Get-NetTCPConnection -LocalPort $env:PORT -ErrorAction SilentlyContinue | Select-Object -First 1

if ($existingProcess) {
    Write-Host "Server already running on port $env:PORT" -ForegroundColor Yellow
    $processId = $existingProcess.OwningProcess
    Write-Host "PID: $processId" -ForegroundColor Yellow
} else {
    # Start server in foreground (PowerShell doesn't need nohup)
    Write-Host "Starting server..." -ForegroundColor Yellow
    
    # Start the server as a background job
    $job = Start-Job -ScriptBlock {
        param($port)
        Set-Location $using:PWD
        python manage.py runserver "0.0.0.0:$port"
    } -ArgumentList $env:PORT
    
    Write-Host "Server starting with Job ID: $($job.Id)" -ForegroundColor Green
    
    # Wait for server to be ready
    Write-Host "Waiting for server to be ready..." -ForegroundColor Yellow
    $maxAttempts = 30
    $attempt = 0
    $serverReady = $false
    
    while ($attempt -lt $maxAttempts) {
        try {
            $response = Invoke-WebRequest -Uri "http://localhost:$env:PORT/provinces/" -TimeoutSec 1 -ErrorAction SilentlyContinue
            if ($response.StatusCode -eq 200) {
                Write-Host "Server is ready!" -ForegroundColor Green
                $serverReady = $true
                break
            }
        } catch {
            # Server not ready yet
        }
        Start-Sleep -Seconds 1
        $attempt++
    }
    
    if (-not $serverReady) {
        Write-Host "Warning: Server may not be fully ready yet" -ForegroundColor Yellow
    }
}

Write-Host "=========================================" -ForegroundColor Green
Write-Host "Server running at http://0.0.0.0:$env:PORT" -ForegroundColor Green
Write-Host "=========================================" -ForegroundColor Green
