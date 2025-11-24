FROM python:3.11-slim
WORKDIR /app
COPY . /app
RUN python -m pip install --upgrade pip && pip install -r requirements.txt
RUN python manage.py migrate --noinput
EXPOSE 8000
ENV PORT=8000
CMD ["python", "manage.py", "runserver", "0.0.0.0:8000"]
