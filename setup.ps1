$ErrorActionPreference = "Stop"

$ProjectDir = "provinces_project"
$python = "python"
if (-not (Get-Command $python -ErrorAction SilentlyContinue)) {
    if (Get-Command "python3" -ErrorAction SilentlyContinue) {
        $python = "python3"
    }
}

Push-Location $ProjectDir

& $python -m pip install --upgrade pip
& $python -m pip install -r ..\requirements.txt

& $python manage.py makemigrations regions --noinput
& $python manage.py migrate --noinput

Pop-Location

Write-Output "Setup complete."
