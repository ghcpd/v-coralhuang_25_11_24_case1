FROM python:3.11-slim

# Set working directory
WORKDIR /app

# Set environment variables
ENV PYTHONUNBUFFERED=1
ENV DJANGO_SETTINGS_MODULE=province_project.settings

# Install system dependencies
RUN apt-get update && apt-get install -y \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy project files
COPY . /app/

# Upgrade pip and install Django
RUN pip install --upgrade pip && \
    pip install Django

# Run migrations
RUN python manage.py makemigrations && \
    python manage.py migrate

# Expose port
EXPOSE 8000

# Run tests by default
CMD ["python", "manage.py", "test", "regions"]
