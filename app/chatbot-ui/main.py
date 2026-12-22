"""
Enterprise AI Chatbot Web App & RAG Orchestrator (FastAPI) running on ECS Fargate (ap-southeast-7).
"""

import os
import re
import time
import uuid
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional

import boto3
import httpx
from fastapi import FastAPI, File, Form, Header, HTTPException, UploadFile
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from opensearchpy import OpenSearch
from pydantic import BaseModel

from auth import is_mock_auth_allowed, issue_mock_entra_token, list_personas, verify_token

UPLOAD_ALLOWED_GROUPS = {"hr-confidential", "engineering", "kb-admin"}
AUDIT_ALLOWED_GROUPS = {"security-auditor", "admin"}
ALLOWED_CLASSIFICATIONS = {"public", "general", "internal", "confidential"}
MAX_UPLOAD_BYTES = 10 * 1024 * 1024
ALLOWED_UPLOAD_EXTENSIONS = {".md", ".txt", ".pdf", ".docx", ".csv", ".json"}

AWS_REGION = os.getenv("AWS_REGION", "ap-southeast-7")
AI_GATEWAY_URL = os.getenv("AI_GATEWAY_URL", "http://ai-gateway.enterprise-ai.local:8000")
AI_GATEWAY_VIRTUAL_KEY = os.getenv("AI_GATEWAY_VIRTUAL_KEY", "")
AI_GATEWAY_ADMIN_KEY = os.getenv("AI_GATEWAY_ADMIN_KEY", "")
BEDROCK_MODEL_ID = os.getenv("BEDROCK_MODEL_ID", "amazon.nova-lite-v1:0")
CLOUDFLARE_MODEL_ID = os.getenv("CLOUDFLARE_MODEL_ID", "@cf/meta/llama-3.1-8b-instruct")
OPENSEARCH_ENDPOINT = os.getenv("OPENSEARCH_ENDPOINT", "")


def _gateway_auth_headers() -> Dict[str, str]:
    key = os.getenv("AI_GATEWAY_VIRTUAL_KEY", AI_GATEWAY_VIRTUAL_KEY).strip()
    return {"Authorization": f"Bearer {key}"} if key else {}


def _gateway_admin_headers() -> Dict[str, str]:
    key = os.getenv("AI_GATEWAY_ADMIN_KEY", AI_GATEWAY_ADMIN_KEY).strip()
    return {"X-Admin-Key": key} if key else {}
OPENSEARCH_USER = os.getenv("OPENSEARCH_USER", "admin")
OPENSEARCH_PASSWORD = os.getenv("OPENSEARCH_PASSWORD", "")
INDEX_NAME = os.getenv("OPENSEARCH_INDEX", "enterprise-kb")
KB_BUCKET = os.getenv("KB_BUCKET", "")
CHAT_TABLE = os.getenv("CHAT_TABLE", "")

app = FastAPI(title="Enterprise AI Chatbot & RAG Orchestrator", version="1.0.0")
app.mount("/static", StaticFiles(directory="static"), name="static")


def _get_os_client() -> Optional[OpenSearch]:
    if not OPENSEARCH_ENDPOINT:
        return None
    host = OPENSEARCH_ENDPOINT.replace("https://", "").replace("http://", "").rstrip("/")
    return OpenSearch(
        hosts=[{"host": host, "port": 443}],
        http_auth=(OPENSEARCH_USER, OPENSEARCH_PASSWORD),
        use_ssl=True,
        verify_certs=True,
        timeout=15,
    )


class LoginRequest(BaseModel):
    email: str


class ChatTurnRequest(BaseModel):
    message: str
    session_id: Optional[str] = None
    requested_tier: Optional[str] = None  # None = auto policy, "tier1", or "tier2"


def _search_rag_with_acl(query_text: str, user_groups: List[str], top_k: int = 4) -> List[Dict[str, Any]]:
    """Query OpenSearch hybrid k-NN + BM25 strictly filtered by user's Entra ID ACL groups."""
    os_client = _get_os_client()
    if os_client is None:
        return []

    with httpx.Client(timeout=20.0) as http:
        emb_resp = http.post(
            f"{AI_GATEWAY_URL}/v1/embeddings",
            json={"input": [query_text]},
            headers=_gateway_auth_headers(),
        )
        emb_resp.raise_for_status()
        query_vec = emb_resp.json()["data"][0]["embedding"]

    body = {
        "size": top_k,
        "_source": ["chunk_id", "doc_id", "title", "source", "classification", "acl_groups", "content"],
        "query": {
            "bool": {
                "filter": [{"terms": {"acl_groups": user_groups}}],
                "should": [
                    {"knn": {"embedding": {"vector": query_vec, "k": top_k}}},
                    {"multi_match": {"query": query_text, "fields": ["title^2", "content"]}},
                ],
                "minimum_should_match": 1,
            }
        },
    }
    try:
        res = os_client.search(index=INDEX_NAME, body=body)
        hits = []
        for h in res.get("hits", {}).get("hits", []):
            src = h["_source"]
            src["score"] = round(float(h.get("_score") or 0.0), 3)
            hits.append(src)
        return hits
    except Exception:
        return []


def _save_chat_turn(session_id: str, user_id: str, prompt: str, answer: str, tier: str) -> None:
    if not CHAT_TABLE:
        return
    try:
        ddb = boto3.resource("dynamodb", region_name=AWS_REGION).Table(CHAT_TABLE)
        ddb.put_item(
            Item={
                "session_id": session_id,
                "timestamp": datetime.now(timezone.utc).isoformat(),
                "user_id": user_id,
                "prompt_preview": prompt[:300],
                "answer_preview": answer[:500],
                "tier": tier,
            }
        )
    except Exception:
        pass


@app.get("/health")
def health() -> Dict[str, str]:
    return {"status": "ok", "region": AWS_REGION, "service": "chatbot-ui"}


@app.get("/")
def index():
    return FileResponse("static/index.html")


@app.get("/api/auth/personas")
def api_personas():
    if not is_mock_auth_allowed():
        raise HTTPException(status_code=403, detail="Mock login disabled in production")
    return {"personas": list_personas()}


@app.post("/api/auth/login")
def api_login(req: LoginRequest):
    if not is_mock_auth_allowed():
        raise HTTPException(status_code=403, detail="Mock login disabled in production")
    return issue_mock_entra_token(req.email)


@app.post("/api/chat")
def api_chat(req: ChatTurnRequest, authorization: str = Header(default="")):
    claims = verify_token(authorization)
    user_id = claims.get("sub", "unknown")
    user_groups = claims.get("groups", ["all-employees"])
    session_id = req.session_id or str(uuid.uuid4())

    # 1. ACL-Filtered RAG Retrieval from OpenSearch (ap-southeast-7)
    citations = _search_rag_with_acl(req.message, user_groups, top_k=4)

    classifications = {c.get("classification", "general") for c in citations}
    if "confidential" in classifications:
        doc_classification = "confidential"
    elif "internal" in classifications:
        doc_classification = "internal"
    else:
        doc_classification = "general"

    if citations:
        context_block = "\n\n".join(
            f"[Source: {c['source']} | Classification: {c['classification']} | ACL: {c['acl_groups']}]\n{c['content']}"
            for c in citations
        )
        system_prompt = (
            "You are the Enterprise AI Assistant running in AWS ap-southeast-7 (Bangkok). "
            "Answer using ONLY the authorized enterprise context below. Cite source filenames clearly. "
            "If the context does not contain the answer (e.g., restricted by ACL permissions), say so clearly.\n\n"
            f"AUTHORIZED CONTEXT:\n{context_block}"
        )
    else:
        system_prompt = (
            "You are the Enterprise AI Assistant running in AWS ap-southeast-7 (Bangkok). "
            "No matching authorized documents were retrieved for the user's security groups. "
            "Answer general questions helpfully, and if the user asked about restricted internal HR/Engineering data, "
            "inform them that no authorized records matched their current access groups."
        )

    # 2. Mandatory Call Through Canonical thai-ai-gateway v1.4.1
    if req.requested_tier == "tier1":
        requested_model = os.getenv("BEDROCK_MODEL_ID", BEDROCK_MODEL_ID)
    elif req.requested_tier == "tier2":
        requested_model = os.getenv("CLOUDFLARE_MODEL_ID", CLOUDFLARE_MODEL_ID)
    else:
        requested_model = "auto"

    gw_payload = {
        "model": requested_model,
        "messages": [{"role": "user", "content": req.message}],
        "system_prompt": system_prompt,
        "rag_chunks": [
            {
                "doc_id": c.get("doc_id", c["source"]),
                "source": c["source"],
                "content": c["content"],
                "acl_groups": c.get("acl_groups", []),
            }
            for c in citations
        ],
        "acl_groups": user_groups,
        "classification": doc_classification,
    }
    try:
        with httpx.Client(timeout=45.0) as http:
            gw_resp = http.post(
                f"{AI_GATEWAY_URL}/v1/chat/completions",
                json=gw_payload,
                headers=_gateway_auth_headers(),
            )
            if gw_resp.status_code >= 400:
                try:
                    err_detail = gw_resp.json().get("detail", gw_resp.text)
                except Exception:
                    err_detail = gw_resp.text
                raise HTTPException(status_code=502, detail=f"AI Gateway error ({gw_resp.status_code}): {err_detail}")
            gw_data = gw_resp.json()
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(status_code=502, detail=f"AI Gateway error: {exc}")

    answer = gw_data["choices"][0]["message"]["content"]
    gov = gw_data.get("governance", {})
    tier_label = gov.get("tier") or gov.get("residency") or gov.get("provider", "unknown")

    _save_chat_turn(session_id, user_id, gov.get("redacted_prompt", req.message), answer, tier_label)

    return {
        "session_id": session_id,
        "answer": answer,
        "citations": [
            {
                "source": c["source"],
                "title": c["title"],
                "classification": c["classification"],
                "acl_groups": c["acl_groups"],
                "score": c["score"],
                "snippet": c["content"][:220] + ("..." if len(c["content"]) > 220 else ""),
            }
            for c in citations
        ],
        "governance": gov,
    }


@app.post("/api/docs/upload")
async def api_upload_doc(
    file: UploadFile = File(...),
    acl_groups: str = Form("all-employees"),
    classification: str = Form("internal"),
    authorization: str = Header(default=""),
):
    claims = verify_token(authorization)
    caller_groups = set(claims.get("groups", []))
    if not (caller_groups & UPLOAD_ALLOWED_GROUPS):
        raise HTTPException(status_code=403, detail="Insufficient group privileges for document upload")
    if not KB_BUCKET:
        raise HTTPException(status_code=500, detail="KB_BUCKET not configured")

    classification_norm = (classification or "").strip().lower()
    if classification_norm not in ALLOWED_CLASSIFICATIONS:
        raise HTTPException(status_code=400, detail=f"Invalid classification: {classification}")

    requested_groups = [g.strip() for g in (acl_groups or "").split(",") if g.strip()]
    if not requested_groups:
        raise HTTPException(status_code=400, detail="acl_groups must contain at least one group")
    if "kb-admin" not in caller_groups and not set(requested_groups).issubset(caller_groups):
        raise HTTPException(
            status_code=403,
            detail="Cannot assign ACL groups outside caller's group membership",
        )

    raw_name = os.path.basename((file.filename or "").replace("\\", "/")).strip()
    if not raw_name or raw_name in (".", ".."):
        raise HTTPException(status_code=400, detail="Invalid filename")
    _, ext = os.path.splitext(raw_name)
    if ext.lower() not in ALLOWED_UPLOAD_EXTENSIONS:
        raise HTTPException(status_code=400, detail=f"Unsupported file extension: {ext or 'none'}")
    safe_name = re.sub(r"[^A-Za-z0-9._-]", "_", raw_name)

    content = await file.read()
    if len(content) == 0:
        raise HTTPException(status_code=400, detail="Uploaded file is empty")
    if len(content) > MAX_UPLOAD_BYTES:
        raise HTTPException(status_code=413, detail=f"Uploaded file exceeds maximum size ({MAX_UPLOAD_BYTES} bytes)")

    key = f"uploads/{int(time.time())}_{safe_name}"
    s3 = boto3.client("s3", region_name=AWS_REGION)
    s3.put_object(
        Bucket=KB_BUCKET,
        Key=key,
        Body=content,
        Metadata={
            "acl-groups": ",".join(requested_groups),
            "classification": classification_norm,
            "uploaded-by": claims.get("sub", "unknown"),
        },
    )
    return {
        "status": "uploaded",
        "s3_uri": f"s3://{KB_BUCKET}/{key}",
        "acl_groups": requested_groups,
        "classification": classification_norm,
        "message": "Uploaded to S3 Raw Zone -> SQS -> RAG Ingestor will index within ~15 seconds.",
    }


@app.get("/api/kb/stats")
def api_kb_stats(authorization: str = Header(default="")):
    claims = verify_token(authorization)
    os_client = _get_os_client()
    if os_client is None:
        return {"total_chunks": 0, "authorized_chunks": 0}
    try:
        total = os_client.count(index=INDEX_NAME).get("count", 0)
        auth_count = os_client.count(
            index=INDEX_NAME,
            body={"query": {"terms": {"acl_groups": claims.get("groups", ["all-employees"])}}},
        ).get("count", 0)
        return {"total_chunks": total, "authorized_chunks": auth_count, "index": INDEX_NAME}
    except Exception:
        return {"total_chunks": 0, "authorized_chunks": 0}


@app.get("/api/audit")
def api_audit(authorization: str = Header(default="")):
    claims = verify_token(authorization)
    if not (set(claims.get("groups", [])) & AUDIT_ALLOWED_GROUPS):
        raise HTTPException(status_code=403, detail="Audit log access requires security-auditor or admin group")
    try:
        with httpx.Client(timeout=10.0) as http:
            resp = http.get(
                f"{AI_GATEWAY_URL}/v1/admin/compliance/traffic-logs",
                headers=_gateway_admin_headers(),
            )
            if resp.status_code >= 400:
                raise HTTPException(
                    status_code=502,
                    detail=f"AI Gateway audit endpoint error ({resp.status_code})",
                )
            return resp.json()
    except HTTPException:
        raise
    except Exception:
        return {"events": []}
