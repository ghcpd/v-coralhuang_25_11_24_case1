FROM python:3.11-slim

WORKDIR /app

# Install system dependencies for scripts (ps, curl)
RUN apt-get update \
    && apt-get install -y --no-install-recommends procps curl \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt ./
RUN python -m pip install --upgrade pip \
    && python -m pip install -r requirements.txt

COPY provinces_project/ provinces_project/
COPY setup.sh run.sh test.sh ./

# Ensure scripts are executable
RUN chmod +x setup.sh run.sh test.sh

# Setup (migrations)
RUN bash setup.sh

# Default command runs tests (unit + integration)
CMD ["bash", "test.sh"]
