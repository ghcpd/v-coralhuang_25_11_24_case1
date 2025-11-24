param()
$ErrorActionPreference = 'Stop'
if (-not $env:PORT) { $env:PORT = '8000' }
$port = $env:PORT

# Simple check if port in use
if (Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue) {
    Write-Host "Port $port already in use. Stop that process or set PORT to a different value."; exit 1
}

# Start server in foreground
Write-Host "Starting server on port $port"
python manage.py runserver 0.0.0.0:$env:PORT
