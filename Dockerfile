FROM python:3.11-slim
WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

COPY . /app

RUN python manage.py migrate --noinput

ENV PORT=8000
EXPOSE ${PORT}

CMD ["python", "manage.py", "runserver", "0.0.0.0:8000"]
