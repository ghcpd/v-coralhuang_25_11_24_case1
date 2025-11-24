FROM python:3.11-slim

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy project files
COPY requirements.txt .
COPY manage.py .
COPY project/ project/
COPY regions/ regions/

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Run migrations
RUN python manage.py migrate

# Expose port
EXPOSE 8000

# Run tests
CMD ["python", "manage.py", "test", "regions", "-v", "2"]
