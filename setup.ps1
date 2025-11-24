Set-StrictMode -Version Latest
# Idempotent setup
python -m pip install --upgrade pip
pip install -r requirements.txt
python manage.py migrate --noinput
Write-Host 'Setup completed. Run ./run.ps1 to start the server.'
