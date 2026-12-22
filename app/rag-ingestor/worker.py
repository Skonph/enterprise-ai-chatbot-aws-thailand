"""
RAG Ingestion Worker (AWS ap-southeast-7):
  1. Ensures Amazon OpenSearch Service k-NN index exists.
  2. Auto-seeds sample-docs/ on first boot if index is empty.
  3. Continuously polls Amazon SQS for S3 upload events, parses multi-format docs,
     requests Thai+English embeddings via the AI Gateway, and indexes with ACLs.
"""

import json
import os
import time
import urllib.parse
from typing import Any, Dict, List

import boto3
import httpx
from opensearchpy import OpenSearch

from chunker import prepare_document_chunks

AWS_REGION = os.getenv("AWS_REGION", "ap-southeast-7")
SQS_QUEUE_URL = os.getenv("SQS_QUEUE_URL", "")
AI_GATEWAY_URL = os.getenv("AI_GATEWAY_URL", "http://ai-gateway.enterprise-ai.local:8000")
AI_GATEWAY_VIRTUAL_KEY = os.getenv("AI_GATEWAY_VIRTUAL_KEY", "")
OPENSEARCH_ENDPOINT = os.getenv("OPENSEARCH_ENDPOINT", "")
OPENSEARCH_USER = os.getenv("OPENSEARCH_USER", "admin")
OPENSEARCH_PASSWORD = os.getenv("OPENSEARCH_PASSWORD", "")
INDEX_NAME = os.getenv("OPENSEARCH_INDEX", "enterprise-kb")
SAMPLE_DOCS_DIR = os.getenv("SAMPLE_DOCS_DIR", "./sample-docs")


def get_os_client() -> OpenSearch:
    host = OPENSEARCH_ENDPOINT.replace("https://", "").replace("http://", "").rstrip("/")
    return OpenSearch(
        hosts=[{"host": host, "port": 443}],
        http_auth=(OPENSEARCH_USER, OPENSEARCH_PASSWORD),
        use_ssl=True,
        verify_certs=True,
        timeout=30,
    )


def ensure_index(client: OpenSearch) -> None:
    if client.indices.exists(index=INDEX_NAME):
        return
    body = {
        "settings": {
            "index": {
                "knn": True,
                "number_of_shards": 1,
                "number_of_replicas": 0,
            }
        },
        "mappings": {
            "properties": {
                "chunk_id": {"type": "keyword"},
                "doc_id": {"type": "keyword"},
                "title": {"type": "text"},
                "source": {"type": "keyword"},
                "classification": {"type": "keyword"},
                "acl_groups": {"type": "keyword"},
                "chunk_index": {"type": "integer"},
                "content": {"type": "text"},
                "embedding": {
                    "type": "knn_vector",
                    "dimension": 384,
                    "method": {
                        "name": "hnsw",
                        "space_type": "cosinesimil",
                        "engine": "lucene",
                    },
                },
            }
        },
    }
    client.indices.create(index=INDEX_NAME, body=body)
    print(f"[rag-ingestor] Created OpenSearch k-NN index '{INDEX_NAME}'")


def embed_texts(texts: List[str]) -> List[List[float]]:
    key = os.getenv("AI_GATEWAY_VIRTUAL_KEY", AI_GATEWAY_VIRTUAL_KEY).strip()
    headers = {"Authorization": f"Bearer {key}"} if key else {}
    with httpx.Client(timeout=60.0) as http:
        resp = http.post(f"{AI_GATEWAY_URL}/v1/embeddings", json={"input": texts}, headers=headers)
        resp.raise_for_status()
        data = resp.json()["data"]
        return [item["embedding"] for item in data]


def index_records(client: OpenSearch, records: List[Dict[str, Any]]) -> int:
    if not records:
        return 0
    vectors = embed_texts([r["content"] for r in records])
    for rec, vec in zip(records, vectors):
        rec["embedding"] = vec
        client.index(index=INDEX_NAME, id=rec["chunk_id"], body=rec, refresh=True)
    return len(records)


def seed_sample_docs(client: OpenSearch) -> None:
    count = client.count(index=INDEX_NAME).get("count", 0)
    if count > 0 or not os.path.isdir(SAMPLE_DOCS_DIR):
        print(f"[rag-ingestor] Index '{INDEX_NAME}' already has {count} chunks; skipping seed.")
        return

    print(f"[rag-ingestor] Seeding sample documents from {SAMPLE_DOCS_DIR}...")
    total = 0
    for fname in sorted(os.listdir(SAMPLE_DOCS_DIR)):
        fpath = os.path.join(SAMPLE_DOCS_DIR, fname)
        if not os.path.isfile(fpath):
            continue
        with open(fpath, "rb") as f:
            raw = f.read()
        records = prepare_document_chunks(fname, raw)
        total += index_records(client, records)
    print(f"[rag-ingestor] Seeded {total} chunks into '{INDEX_NAME}'.")


def process_s3_record(os_client: OpenSearch, s3_client: Any, bucket: str, key: str) -> None:
    obj = s3_client.get_object(Bucket=bucket, Key=key)
    raw_bytes = obj["Body"].read()
    meta = obj.get("Metadata", {})
    acl_raw = meta.get("acl-groups", "all-employees")
    acl_groups = [g.strip() for g in acl_raw.split(",") if g.strip()]
    classification = meta.get("classification", "internal")
    records = prepare_document_chunks(
        filename=os.path.basename(key),
        raw_bytes=raw_bytes,
        default_acl_groups=acl_groups,
        default_classification=classification,
    )
    indexed = index_records(os_client, records)
    print(f"[rag-ingestor] Indexed s3://{bucket}/{key} -> {indexed} chunks (acl={acl_groups})")


def main() -> None:
    if not OPENSEARCH_ENDPOINT:
        raise RuntimeError("OPENSEARCH_ENDPOINT must be set")

    os_client = None
    for attempt in range(20):
        try:
            os_client = get_os_client()
            ensure_index(os_client)
            seed_sample_docs(os_client)
            break
        except Exception as exc:
            print(f"[rag-ingestor] Waiting for OpenSearch/AI Gateway (attempt {attempt + 1}): {exc}")
            time.sleep(10)

    if os_client is None:
        raise RuntimeError("Failed to initialize OpenSearch client")

    if not SQS_QUEUE_URL:
        print("[rag-ingestor] SQS_QUEUE_URL not set; idling after seed.")
        while True:
            time.sleep(60)

    sqs = boto3.client("sqs", region_name=AWS_REGION)
    s3 = boto3.client("s3", region_name=AWS_REGION)
    print(f"[rag-ingestor] Polling SQS {SQS_QUEUE_URL}...")

    while True:
        try:
            resp = sqs.receive_message(
                QueueUrl=SQS_QUEUE_URL,
                MaxNumberOfMessages=5,
                WaitTimeSeconds=20,
            )
            for msg in resp.get("Messages", []):
                body = json.loads(msg["Body"])
                for rec in body.get("Records", []):
                    bucket = rec["s3"]["bucket"]["name"]
                    key = urllib.parse.unquote_plus(rec["s3"]["object"]["key"])
                    process_s3_record(os_client, s3, bucket, key)
                sqs.delete_message(QueueUrl=SQS_QUEUE_URL, ReceiptHandle=msg["ReceiptHandle"])
        except Exception as exc:
            print(f"[rag-ingestor] Poll error: {exc}")
            time.sleep(5)


if __name__ == "__main__":
    main()
