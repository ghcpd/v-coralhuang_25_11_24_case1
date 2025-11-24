Param()
Set-StrictMode -Version Latest

$port = $env:PORT
if (-not $port) { $env:PORT = 8000; $port = 8000 }

function Test-Listening {
    param($port)
    try {
        $tcp = New-Object System.Net.Sockets.TcpClient('127.0.0.1', [int]$port)
        $tcp.Close()
        return $true
    }
    catch { return $false }
}

if (Test-Listening -port $port) {
    Write-Output "Server already listening on port $port"
    exit 0
}

Write-Output "Starting server on 0.0.0.0:$port"
Start-Process python -ArgumentList 'manage.py','runserver','0.0.0.0:'+$port -NoNewWindow

Write-Output "Waiting for server to become healthy..."
$healthy = $false
for ($i=0; $i -lt 15; $i++) {
    try {
        $resp = Invoke-WebRequest -UseBasicParsing -Uri "http://127.0.0.1:$port/provinces/" -Method GET -TimeoutSec 2
        if ($resp.StatusCode -eq 200) { $healthy = $true; break }
    }
    catch { }
    Start-Sleep -Seconds 1
}

if (-not $healthy) { Write-Error "Server did not become healthy in time."; exit 1 }

Write-Output "Server healthy"
