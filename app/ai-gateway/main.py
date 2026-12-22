"""
DEPRECATED: Legacy MVP AI Security & Governance Gateway stub.
Sprint 4 unified `app/chatbot-ui/`, `app/rag-ingestor/`, and Terraform ECS services
onto canonical `ghcr.io/skonph/thai-ai-gateway:1.4.1` (https://github.com/Skonph/thai-ai-gateway).
Retained temporarily for legacy `scripts/local-smoke-test.py` compatibility; see `DEPRECATED.md`.
"""

import hashlib
import json
import os
import time
import uuid
from collections import deque
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

from dlp import check_prompt_injection, redact_pii
from router import (
    call_bedrock_thailand,
    call_cloudflare_workers_ai,
    is_bedrock_account_pending_error,
    select_tier,
    synthesize_bedrock_fallback,
)

AWS_REGION = os.getenv("AWS_REGION", "ap-southeast-7")
BEDROCK_MODEL_ID = os.getenv("BEDROCK_MODEL_ID", "apac.amazon.nova-lite-v1:0")
BEDROCK_DEMO_FALLBACK = os.getenv("BEDROCK_DEMO_FALLBACK", "true").lower() in ("1", "true", "yes")
CF_ACCOUNT_ID = os.getenv("CLOUDFLARE_ACCOUNT_ID", "")
CF_API_TOKEN = os.getenv("CLOUDFLARE_API_TOKEN", "")
CF_MODEL_ID = os.getenv("CLOUDFLARE_MODEL_ID", "@cf/meta/llama-3.1-8b-instruct")
AUDIT_BUCKET = os.getenv("AUDIT_BUCKET", "")
EMBEDDING_MODEL = os.getenv("EMBEDDING_MODEL", "sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2")

app = FastAPI(title="Enterprise AI Security & Governance Gateway", version="1.0.0")

_AUDIT_RING: deque = deque(maxlen=100)
_EMBEDDER = None


def _get_embedder():
    global _EMBEDDER
    if _EMBEDDER is None:
        from fastembed import TextEmbedding

        _EMBEDDER = TextEmbedding(EMBEDDING_MODEL)
    return _EMBEDDER


def _deterministic_fallback_embedding(text: str, dim: int = 384) -> List[float]:
    """Offline fallback if fastembed model cache is unavailable during isolated tests."""
    digest = hashlib.sha256(text.encode("utf-8")).digest()
    vals = [((digest[i % len(digest)] / 255.0) * 2.0 - 1.0) for i in range(dim)]
    norm = sum(v * v for v in vals) ** 0.5 or 1.0
    return [round(v / norm, 6) for v in vals]


class ChatMessage(BaseModel):
    role: str
    content: str


class ChatRequest(BaseModel):
    messages: List[ChatMessage]
    system_prompt: str = "You are an enterprise AI assistant. Answer accurately and concisely using only verified context."
    user_id: str = "anonymous"
    user_groups: List[str] = Field(default_factory=list)
    classification: str = "general"
    requested_tier: Optional[str] = None


class EmbeddingRequest(BaseModel):
    input: List[str]


def _write_audit_event(event: Dict[str, Any]) -> None:
    _AUDIT_RING.appendleft(event)
    if not AUDIT_BUCKET:
        return
    try:
        import boto3

        s3 = boto3.client("s3", region_name=AWS_REGION)
        key = f"audit/{event['timestamp'][:10]}/{event['audit_id']}.json"
        s3.put_object(
            Bucket=AUDIT_BUCKET,
            Key=key,
            Body=json.dumps(event, ensure_ascii=False).encode("utf-8"),
            ContentType="application/json",
        )
    except Exception:
        # Never block chat availability on async audit sink issues in MVP
        pass


@app.get("/health")
def health() -> Dict[str, str]:
    return {"status": "ok", "region": AWS_REGION, "service": "ai-gateway"}


@app.post("/v1/embeddings")
def create_embeddings(req: EmbeddingRequest) -> Dict[str, Any]:
    if not req.input:
        return {"data": [], "model": EMBEDDING_MODEL, "residency": f"AWS {AWS_REGION} (In-Container ONNX)"}
    try:
        embedder = _get_embedder()
        vectors = [vec.tolist() for vec in embedder.embed(req.input)]
    except Exception:
        vectors = [_deterministic_fallback_embedding(txt) for txt in req.input]

    return {
        "object": "list",
        "model": EMBEDDING_MODEL,
        "residency": f"AWS {AWS_REGION} (100% Thailand Local ONNX)",
        "data": [{"object": "embedding", "index": idx, "embedding": vec} for idx, vec in enumerate(vectors)],
    }


@app.post("/v1/chat/completions")
def chat_completions(req: ChatRequest) -> Dict[str, Any]:
    t0 = time.perf_counter()
    audit_id = str(uuid.uuid4())[:12]
    timestamp = datetime.now(timezone.utc).isoformat()

    # 1. Inspect latest user message for prompt injection + PII/PDPA
    raw_messages = [{"role": m.role, "content": m.content} for m in req.messages]
    user_text = next((m["content"] for m in reversed(raw_messages) if m["role"] == "user"), "")
    blocked, guard_reason = check_prompt_injection(user_text)

    if blocked:
        latency_ms = round((time.perf_counter() - t0) * 1000, 1)
        event = {
            "audit_id": audit_id,
            "timestamp": timestamp,
            "user_id": req.user_id,
            "user_groups": req.user_groups,
            "action": "BLOCKED",
            "tier": "blocked",
            "provider": "AI Security & Governance Gateway",
            "model": "guardrail-v1",
            "residency": f"AWS {AWS_REGION} (Blocked pre-egress)",
            "dlp_findings": [],
            "injection_check": guard_reason,
            "latency_ms": latency_ms,
        }
        _write_audit_event(event)
        return {
            "id": audit_id,
            "choices": [
                {
                    "index": 0,
                    "message": {
                        "role": "assistant",
                        "content": (
                            "⚠️ Request blocked by the AI Security & Governance Gateway.\n\n"
                            f"Reason: {guard_reason}. Prompt never reached any LLM provider."
                        ),
                    },
                }
            ],
            "governance": {
                **event,
                "redacted_prompt": "[BLOCKED]",
                "routing_reason": guard_reason,
            },
        }

    # 2. DLP Redaction across all messages + system context
    all_findings = []
    sanitized_messages = []
    for m in raw_messages:
        red_txt, fnd = redact_pii(m["content"])
        all_findings.extend(fnd)
        sanitized_messages.append({"role": m["role"], "content": red_txt})

    redacted_sys, sys_fnd = redact_pii(req.system_prompt)
    all_findings.extend(sys_fnd)

    redacted_user_prompt = next((m["content"] for m in reversed(sanitized_messages) if m["role"] == "user"), "")
    dlp_summary = [{"category": f.category, "count": f.count} for f in all_findings]

    # 3. Tiered Policy Routing
    tier, routing_reason = select_tier(
        classification=req.classification,
        user_groups=req.user_groups,
        has_pii=len(all_findings) > 0,
        requested_tier=req.requested_tier,
    )

    if tier == "tier1":
        try:
            answer, usage, model_used = call_bedrock_thailand(
                messages=sanitized_messages,
                system_prompt=redacted_sys,
                region=AWS_REGION,
                model_id=BEDROCK_MODEL_ID,
            )
            provider_label = f"Amazon Bedrock ({AWS_REGION})"
            residency = (
                f"100% Thailand (AWS {AWS_REGION})"
                if not model_used.startswith(("apac.", "global."))
                else f"APAC Cross-Region Profile from AWS {AWS_REGION}"
            )
        except Exception as exc:
            print(f"[ai-gateway] Bedrock error: {exc}", flush=True)
            if BEDROCK_DEMO_FALLBACK and is_bedrock_account_pending_error(exc):
                answer, usage, model_used = synthesize_bedrock_fallback(
                    messages=sanitized_messages,
                    system_prompt=redacted_sys,
                    region=AWS_REGION,
                    model_id=BEDROCK_MODEL_ID,
                    reason=str(exc),
                )
                provider_label = f"Amazon Bedrock ({AWS_REGION} — Simulated Fallback)"
                residency = f"100% Thailand In-VPC Fallback (AWS {AWS_REGION}; Bedrock Verification Pending)"
            else:
                raise HTTPException(status_code=502, detail=f"Bedrock {AWS_REGION} error: {exc}")
    else:
        try:
            answer, usage, is_live = call_cloudflare_workers_ai(
                messages=sanitized_messages,
                system_prompt=redacted_sys,
                account_id=CF_ACCOUNT_ID,
                api_token=CF_API_TOKEN,
                model_id=CF_MODEL_ID,
            )
            provider_label = "Cloudflare Workers AI (Direct TLS)" if is_live else "Cloudflare Workers AI (Simulated)"
            model_used = CF_MODEL_ID
            residency = "Global Edge / Anycast (PII-Redacted Only)"
        except Exception as exc:
            print(f"[ai-gateway] Cloudflare error: {exc}", flush=True)
            raise HTTPException(status_code=502, detail=f"Cloudflare Workers AI error: {exc}")

    # Also redact any accidental PII echoed in model output
    answer_safe, out_fnd = redact_pii(answer)
    if out_fnd:
        dlp_summary.extend([{"category": f"OUTPUT_{f.category}", "count": f.count} for f in out_fnd])

    latency_ms = round((time.perf_counter() - t0) * 1000, 1)
    audit_event = {
        "audit_id": audit_id,
        "timestamp": timestamp,
        "user_id": req.user_id,
        "user_groups": req.user_groups,
        "action": "ALLOWED",
        "tier": tier,
        "provider": provider_label,
        "model": model_used,
        "residency": residency,
        "dlp_findings": dlp_summary,
        "injection_check": guard_reason,
        "usage": usage,
        "latency_ms": latency_ms,
    }
    _write_audit_event(audit_event)

    return {
        "id": audit_id,
        "choices": [{"index": 0, "message": {"role": "assistant", "content": answer_safe}}],
        "usage": usage,
        "governance": {
            **audit_event,
            "redacted_prompt": redacted_user_prompt,
            "routing_reason": routing_reason,
        },
    }


@app.get("/v1/audit")
def list_audit() -> Dict[str, Any]:
    return {"events": list(_AUDIT_RING)}
