param()
$ErrorActionPreference = 'Stop'
if (-not $env:PORT) { $env:PORT = '8000' }
$port = $env:PORT

function Start-ServerIfNeeded {
    if (-not (Test-Connection -ComputerName 127.0.0.1 -Quiet -Count 1)) {
        # Try request
    }
    try {
        $resp = Invoke-RestMethod -Uri "http://127.0.0.1:$port/provinces/" -Method Get -ErrorAction Stop
    } catch {
        Write-Host "Starting server on port $port"
        Start-Process -FilePath python -ArgumentList @('manage.py','runserver', "0.0.0.0:$port") -NoNewWindow
        Start-Sleep -Seconds 2
    }
}

Start-ServerIfNeeded

Write-Host 'Running Django unit tests'
python manage.py test

# Use Invoke-RestMethod to do integration flow
$base = "http://127.0.0.1:$port/provinces/"

Write-Host 'Initial GET'
$resp = Invoke-RestMethod -Uri $base -Method Get

Write-Host 'Create province'
$create = Invoke-RestMethod -Uri (${base}+"create/") -Method Post -Body (@{ name = 'Testland' } | ConvertTo-Json) -ContentType 'application/json'
$id = $create.id
if ($create.name -ne 'Testland') { Write-Error 'Create returned wrong name' }

Write-Host 'Confirm create in list'
$resp = Invoke-RestMethod -Uri $base -Method Get
if ($resp.Name -notcontains 'Testland' -and ($resp | Where-Object { $_.name -eq 'Testland' }) -eq $null ) { Write-Error 'Create not found in list' }

Write-Host 'Update province'
$update = Invoke-RestMethod -Uri (${base}+$id+"/update/") -Method Put -Body (@{ name = 'NewName' } | ConvertTo-Json) -ContentType 'application/json'
if ($update.name -ne 'NewName') { Write-Error 'Update failed' }

Write-Host 'Confirm update'
$resp = Invoke-RestMethod -Uri $base -Method Get
if (($resp | Where-Object { $_.name -eq 'NewName' }) -eq $null) { Write-Error 'Updated name not in list' }

Write-Host 'Delete province'
Invoke-RestMethod -Uri (${base}+$id+"/delete/") -Method Delete

Write-Host 'Confirm delete'
$resp = Invoke-RestMethod -Uri $base -Method Get
if (($resp | Where-Object { $_.name -eq 'NewName' }) -ne $null) { Write-Error 'Delete failed to remove province' }

Write-Host 'Integration tests passed'
