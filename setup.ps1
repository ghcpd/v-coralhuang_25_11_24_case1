Set-StrictMode -Version Latest
Write-Output "Installing/upgrading pip and dependencies..."
python -m pip install --upgrade pip
pip install -r requirements.txt

Write-Output "Applying migrations..."
python manage.py migrate --noinput

Write-Output "Setup finished. Run .\run.ps1 to start server."
