# run.ps1 - Start Django development server

# Set default PORT if not set
$Port = if ($env:PORT) { $env:PORT } else { 8000 }

Write-Host "=== Starting Django Server on port $Port ===" -ForegroundColor Green

# Use python3 if available, otherwise python
$PythonCmd = if (Get-Command python3 -ErrorAction SilentlyContinue) { "python3" } else { "python" }

# Check if a server is already running on this port
$PortInUse = Test-NetConnection -ComputerName localhost -Port $Port -WarningAction SilentlyContinue | Select-Object -ExpandProperty TcpTestSucceeded

if ($PortInUse) {
    Write-Host "Server already running on port $Port" -ForegroundColor Yellow
} else {
    Write-Host "Starting server..." -ForegroundColor Green
}

# Start the server in the foreground
& $PythonCmd manage.py runserver "0.0.0.0:$Port"
