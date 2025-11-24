#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="provinces_project"
PYTHON_BIN=${PYTHON_BIN:-python}
if ! command -v "$PYTHON_BIN" >/dev/null 2>&1; then
  if command -v python3 >/dev/null 2>&1; then
    PYTHON_BIN=python3
  fi
fi

cd "$PROJECT_DIR"

# Upgrade pip and install dependencies
"$PYTHON_BIN" -m pip install --upgrade pip
"$PYTHON_BIN" -m pip install -r ../requirements.txt

# Run migrations (idempotent)
"$PYTHON_BIN" manage.py makemigrations regions --noinput
"$PYTHON_BIN" manage.py migrate --noinput

echo "Setup complete."
