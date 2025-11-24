param([int]$Port = 8000)
$env:PORT = $Port
Write-Host "Starting server on port $env:PORT"
python manage.py runserver 0.0.0.0:$env:PORT