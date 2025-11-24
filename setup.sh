#!/usr/bin/env bash
set -euo pipefail

python -m pip install --upgrade pip
pip install -r requirements.txt
python manage.py migrate --noinput

echo "Setup completed. Run './run.sh' to start the server on default port 8000 or set PORT env var."