FROM python:3.11-slim

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

COPY app/rag-ingestor/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app/rag-ingestor/ .
COPY sample-docs/ ./sample-docs/

CMD ["python", "worker.py"]
