#!/usr/bin/env bash
set -euo pipefail

echo "Installing/ensuring dependencies..."
python -m pip install --upgrade pip
pip install -r requirements.txt

echo "Running migrations (idempotent)..."
python manage.py migrate --noinput

echo "Done. To run server: ./run.sh" 
