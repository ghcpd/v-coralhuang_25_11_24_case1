#!/bin/bash
# setup.sh - Initialize Django project (idempotent)

set -e

echo "=== Django Province Cache Invalidation Setup ==="

# Check Python is available
if ! command -v python3 &> /dev/null && ! command -v python &> /dev/null; then
    echo "Error: Python not found"
    exit 1
fi

# Use python3 if available, otherwise python
PYTHON="python3"
if ! command -v python3 &> /dev/null; then
    PYTHON="python"
fi

echo "Using Python: $PYTHON"

# Upgrade pip
echo "Upgrading pip..."
$PYTHON -m pip install --upgrade pip

# Install Django
echo "Installing dependencies from requirements.txt..."
$PYTHON -m pip install -r requirements.txt

# Run migrations
echo "Running migrations..."
$PYTHON manage.py migrate

echo "=== Setup complete ==="
