Set-StrictMode -Version Latest
python -m pip install --upgrade pip
pip install -r requirements.txt
python manage.py migrate --noinput
Write-Host "Setup complete"