$ErrorActionPreference = "Stop"

$ProjectDir = "provinces_project"
$port = if ($env:PORT) { [int]$env:PORT } else { 8000 }
$python = "python"
if (-not (Get-Command $python -ErrorAction SilentlyContinue)) {
    if (Get-Command "python3" -ErrorAction SilentlyContinue) {
        $python = "python3"
    }
}

Push-Location $ProjectDir

# Unit tests
& $python manage.py test

# Start server for integration tests
$pidFile = ".testserver.pid"
$logFile = "testserver.log"

$startInfo = New-Object System.Diagnostics.ProcessStartInfo
$startInfo.FileName = $python
$startInfo.Arguments = "manage.py runserver 0.0.0.0:$port"
$startInfo.RedirectStandardOutput = $true
$startInfo.RedirectStandardError = $true
$startInfo.UseShellExecute = $false
$startInfo.CreateNoWindow = $true
$startInfo.WorkingDirectory = (Get-Location).Path

$process = [System.Diagnostics.Process]::Start($startInfo)
$processId = $process.Id
Set-Content -Path $pidFile -Value $processId
Write-Output "Started test server (PID $processId) on port $port..."

# Pipe output to log file asynchronously
Start-Job -ScriptBlock {
    param($procId, $logFilePath)
    $proc = Get-Process -Id $procId -ErrorAction SilentlyContinue
    if ($proc) {
        $readerOut = $proc.StandardOutput
        $readerErr = $proc.StandardError
        while (-not $proc.HasExited) {
            if (-not $readerOut.EndOfStream) { $line = $readerOut.ReadLine(); Add-Content -Path $logFilePath -Value $line }
            if (-not $readerErr.EndOfStream) { $line = $readerErr.ReadLine(); Add-Content -Path $logFilePath -Value $line }
            Start-Sleep -Milliseconds 200
        }
    }
} -ArgumentList $processId, $logFile | Out-Null

# Readiness check
$maxAttempts = 30
$ready = $false
for ($i = 0; $i -lt $maxAttempts; $i++) {
    try {
        $resp = Invoke-WebRequest -Uri "http://127.0.0.1:$port/provinces/" -UseBasicParsing -TimeoutSec 2
        if ($resp.StatusCode -lt 500) { $ready = $true; break }
    } catch {
        # ignore
    }
    Start-Sleep -Seconds 1
}
if (-not $ready) {
    Write-Output "Test server failed to start. Check $logFile"
    try { Stop-Process -Id $processId -Force } catch {}
    Pop-Location
    exit 1
}

function Invoke-Json($Method, $Path, $Body, $ExpectedStatus) {
    $url = "http://127.0.0.1:$port$Path"
    $jsonBody = $null
    if ($Body) { $jsonBody = $Body | ConvertTo-Json -Depth 5 }
    $resp = $null
    try {
        $resp = Invoke-WebRequest -Method $Method -Uri $url -Body $jsonBody -ContentType 'application/json' -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
    } catch {
        if ($_.Exception.Response -is [System.Net.HttpWebResponse]) {
            $httpResp = $_.Exception.Response
            $stream = $httpResp.GetResponseStream()
            $reader = New-Object System.IO.StreamReader($stream)
            $contentStr = $reader.ReadToEnd()
            $resp = [pscustomobject]@{ StatusCode = [int]$httpResp.StatusCode; Content = $contentStr }
        } else {
            throw
        }
    }
    $status = [int]$resp.StatusCode
    if ($ExpectedStatus -and $status -ne $ExpectedStatus) {
        $content = $resp.Content | Out-String
        throw "${Method} ${Path} expected ${ExpectedStatus} got ${status} body=${content}"
    }
    $contentStr = $resp.Content
    if (-not [string]::IsNullOrWhiteSpace($contentStr)) {
        try { $json = $contentStr | ConvertFrom-Json } catch { $json = $contentStr }
    } else { $json = $null }
    return @{ Status = $status; Body = $json }
}

# Integration flow
$guid = [guid]::NewGuid().ToString('N').Substring(0,8)
$name = "Testland-$guid"
$updatedName = "$name-updated"

$response = Invoke-Json -Method GET -Path '/provinces/' -Body $null -ExpectedStatus 200
if ($response.Body -and $response.Body.Count -gt 0) {
    Write-Output "Initial list not empty (ok, but continuing)."
}

$response = Invoke-Json -Method POST -Path '/provinces/' -Body @{ name = $name } -ExpectedStatus 201
$provinceId = $response.Body.id

$response = Invoke-Json -Method GET -Path '/provinces/' -Body $null -ExpectedStatus 200
if (-not ($response.Body | Where-Object { $_.name -eq $name })) {
    throw "List missing created province: $($response.Body | ConvertTo-Json -Depth 5)"
}

$response = Invoke-Json -Method PUT -Path "/provinces/$provinceId/" -Body @{ name = $updatedName } -ExpectedStatus 200

$response = Invoke-Json -Method GET -Path '/provinces/' -Body $null -ExpectedStatus 200
if (-not ($response.Body | Where-Object { $_.name -eq $updatedName })) {
    throw "List missing updated province: $($response.Body | ConvertTo-Json -Depth 5)"
}
if ($response.Body | Where-Object { $_.name -eq $name }) {
    throw "Old name still present after update: $($response.Body | ConvertTo-Json -Depth 5)"
}

$response = Invoke-Json -Method DELETE -Path "/provinces/$provinceId/" -Body $null -ExpectedStatus 204

$response = Invoke-Json -Method GET -Path '/provinces/' -Body $null -ExpectedStatus 200
if ($response.Body | Where-Object { $_.name -eq $updatedName }) {
    throw "Deleted province still present: $($response.Body | ConvertTo-Json -Depth 5)"
}

Write-Output "Integration flow succeeded"

# Cleanup server
if (Test-Path $pidFile) {
    $existingPid = Get-Content $pidFile -ErrorAction SilentlyContinue
    if ($existingPid) {
        try { Stop-Process -Id $existingPid -Force -ErrorAction SilentlyContinue } catch {}
    }
    Remove-Item $pidFile -ErrorAction SilentlyContinue
}

Pop-Location
Write-Output "All tests passed."
