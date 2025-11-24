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

$pidFile = ".server.pid"
$logFile = "server.log"

if (Test-Path $pidFile) {
    $existingPid = Get-Content $pidFile -ErrorAction SilentlyContinue
    if ($existingPid) {
        try {
            $proc = Get-Process -Id $existingPid -ErrorAction Stop
            Write-Output "Django server already running (PID $existingPid)"
            Pop-Location
            exit 0
        } catch {
            Remove-Item $pidFile -ErrorAction SilentlyContinue
        }
    }
}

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
Write-Output "Started server (PID $processId) on port $port..."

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
for ($i = 0; $i -lt $maxAttempts; $i++) {
    try {
        $response = Invoke-WebRequest -Uri "http://127.0.0.1:$port/provinces/" -UseBasicParsing -TimeoutSec 2
        if ($response.StatusCode -lt 500) {
            Write-Output "Server is ready at http://127.0.0.1:$port/provinces/"
            Pop-Location
            exit 0
        }
    } catch {
        # ignore and retry
    }
    Start-Sleep -Seconds 1
}

Write-Output "Server did not become ready in time. Check $logFile"
try { Stop-Process -Id $processId -Force } catch {}
Pop-Location
exit 1
