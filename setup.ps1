# setup.ps1 - Initialize Django project (idempotent)

Write-Host "=== Django Province Cache Invalidation Setup ===" -ForegroundColor Green

# Check Python is available
$PythonCmd = if (Get-Command python3 -ErrorAction SilentlyContinue) { "python3" } else { "python" }

if (-not (Get-Command $PythonCmd -ErrorAction SilentlyContinue)) {
    Write-Host "Error: Python not found" -ForegroundColor Red
    exit 1
}

Write-Host "Using Python: $PythonCmd"

# Upgrade pip
Write-Host "Upgrading pip..."
& $PythonCmd -m pip install --upgrade pip

# Install Django
Write-Host "Installing dependencies from requirements.txt..."
& $PythonCmd -m pip install -r requirements.txt

# Run migrations
Write-Host "Running migrations..."
& $PythonCmd manage.py migrate

Write-Host "=== Setup complete ===" -ForegroundColor Green
