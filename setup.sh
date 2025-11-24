#!/bin/bash
# setup.sh - Set up the Django project environment

set -e

echo "========================================="
echo "Setting up Province Django Project"
echo "========================================="

# Upgrade pip
echo "Upgrading pip..."
python -m pip install --upgrade pip

# Install dependencies
echo "Installing Django and dependencies..."
pip install Django

# Run migrations
echo "Running database migrations..."
python manage.py makemigrations
python manage.py migrate

echo "========================================="
echo "Setup completed successfully!"
echo "========================================="
