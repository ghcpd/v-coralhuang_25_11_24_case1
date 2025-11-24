Set-StrictMode -Version Latest
$port = $env:PORT
if (-not $port) { $env:PORT = 8000; $port = 8000 }

Write-Output "Running Django unit tests..."
if (-not (python manage.py test)) { Write-Error "Unit tests failed"; exit 1 }

function Test-Listening {
    param($port)
    try { $tcp = New-Object System.Net.Sockets.TcpClient('127.0.0.1', [int]$port); $tcp.Close(); return $true } catch { return $false }
}

if (-not (Test-Listening -port $port)) {
    Write-Output "Starting temporary server for integration tests..."
    Start-Process python -ArgumentList 'manage.py','runserver','0.0.0.0:'+$port -NoNewWindow
    Start-Sleep -Seconds 1
    $serverStarted = $true
} else { $serverStarted = $false }

function Invoke-Http($method, $url, $body=$null) {
    try {
        if ($body -ne $null) {
            $r = Invoke-RestMethod -Method $method -Uri $url -Body $body -ContentType 'application/json' -ErrorAction Stop
            return $r
        } else {
            $r = Invoke-RestMethod -Method $method -Uri $url -ErrorAction Stop
            return $r
        }
    } catch {
        Write-Error "HTTP $method failed for $url : $_"
        exit 2
    }
}

$base = "http://127.0.0.1:$port/provinces/"

Write-Output "Check GET -> should be empty"
$start = Invoke-Http -method GET -url $base
if ($start -ne @()) { Write-Error "Expected empty array from GET, got: $start"; exit 2 }

Write-Output "Create province via POST"
$created = Invoke-Http -method POST -url $base -body '{"name":"IntegrationPS"}'
Write-Output "Created: $created"

$list = Invoke-Http -method GET -url $base
if ($list.Count -eq 0 -or $list[0].name -ne 'IntegrationPS') { Write-Error "Create not visible via GET: $list"; exit 2 }

Write-Output "Update via PUT"
$id = $list[0].id
Invoke-Http -method PUT -url ($base + $id + '/') -body '{"name":"IntegrationPS-Updated"}'

$after = Invoke-Http -method GET -url $base
if ($after[0].name -ne 'IntegrationPS-Updated') { Write-Error "Update didn't show up: $after"; exit 2 }

Write-Output "Delete via DELETE"
try {
    Invoke-RestMethod -Method DELETE -Uri ($base + $id + '/') -ErrorAction Stop -OutVariable delresp
} catch { Write-Error "Delete failed"; exit 2 }

$end = Invoke-Http -method GET -url $base
if ($end -ne @()) { Write-Error "Expected empty list after delete, got: $end"; exit 2 }

Write-Output "Integration HTTP checks passed"

if ($serverStarted) { Write-Output "Server was started by test script — stopping manually may be required." }

Write-Output "All checks OK"
