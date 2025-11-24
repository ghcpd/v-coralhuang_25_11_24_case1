param([int]$Port = 8000)
$env:PORT = $Port
python manage.py test

$base = "http://127.0.0.1:$env:PORT"
if (!(Get-Command curl -ErrorAction SilentlyContinue)) {
    Write-Host "curl not found, skipping HTTP integration checks"
    exit 0
}

(curl "$base/provinces/" -s) | Out-String | Out-Null
$p = curl -s -X POST "$base/provinces/create/" -H "Content-Type: application/json" -d '{"name":"Testland"}'
$id = ($p | ConvertFrom-Json).id
if (-not (curl -s "$base/provinces/" | Select-String "Testland")) { exit 1 }
curl -s -X PUT "$base/provinces/$id/" -H "Content-Type: application/json" -d '{"name":"NewName"}' > $null
if (-not (curl -s "$base/provinces/" | Select-String "NewName")) { exit 2 }
curl -s -X DELETE "$base/provinces/$id/" > $null
if (curl -s "$base/provinces/" | Select-String "NewName") { exit 3 }
Write-Host "Integration checks passed"