FROM python:3.11-slim

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

COPY app/rag-ingestor/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app/rag-ingestor/ .
COPY sample-docs/ ./sample-docs/

RUN useradd --system --uid 10001 --create-home appuser && chown -R appuser:appuser /app
USER appuser

CMD ["python", "worker.py"]
