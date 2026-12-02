"""
Hybrid Tiered LLM Policy Router for AWS ap-southeast-7 (Thailand):
  - Tier-1 (100% Thailand Residency): Amazon Bedrock Converse API in ap-southeast-7
  - Tier-2 (Non-Sensitive / PII-Redacted Only): Cloudflare Workers AI direct API (with mock fallback)
"""

import os
from typing import Dict, List, Optional, Tuple


def select_tier(
    classification: str,
    user_groups: List[str],
    has_pii: bool,
    requested_tier: Optional[str] = None,
) -> Tuple[str, str]:
    """Determine (tier, reason) based on sensitivity, RBAC, DLP findings, and optional override."""
    if requested_tier == "tier1":
        return "tier1", "Explicitly pinned to Tier-1 (Thailand 100% Residency)"
    if has_pii:
        return "tier1", "PII/PDPA detected -> Enforced Tier-1 (100% Thailand Residency)"
    if classification == "confidential" or "hr-confidential" in user_groups:
        return "tier1", "Confidential classification / HR group -> Enforced Tier-1 (Thailand Only)"
    if classification == "internal" or "engineering" in user_groups:
        if requested_tier == "tier2":
            return "tier2", "Non-PII redacted prompt -> Routed to Tier-2 (Cloudflare Workers AI)"
        return "tier1", "Internal enterprise context -> Routed to Tier-1 (Bedrock ap-southeast-7)"
    return "tier2", "Non-sensitive & PII-clean -> Routed to Tier-2 (Cloudflare Workers AI)"


def call_bedrock_thailand(
    messages: List[Dict[str, str]],
    system_prompt: str,
    region: str,
    model_id: str,
) -> Tuple[str, Dict[str, int], str]:
    """Invoke Amazon Bedrock Converse API in ap-southeast-7, auto-resolving inference profiles if needed."""
    import boto3
    from botocore.exceptions import ClientError

    client = boto3.client("bedrock-runtime", region_name=region)
    converse_messages = [
        {"role": m["role"], "content": [{"text": m["content"]}]}
        for m in messages
        if m["role"] in ("user", "assistant")
    ]

    candidates = [model_id]
    if "." in model_id and not model_id.startswith(("apac.", "global.", "us.", "eu.", "arn:")):
        candidates.extend([f"apac.{model_id}", f"global.{model_id}"])

    last_exc = None
    for candidate in candidates:
        try:
            response = client.converse(
                modelId=candidate,
                messages=converse_messages,
                system=[{"text": system_prompt}] if system_prompt else [],
                inferenceConfig={"maxTokens": 700, "temperature": 0.2},
            )
            parts = response["output"]["message"]["content"]
            answer = "".join(p.get("text", "") for p in parts)
            usage = response.get("usage", {})
            return (
                answer,
                {
                    "prompt_tokens": int(usage.get("inputTokens", 0)),
                    "completion_tokens": int(usage.get("outputTokens", 0)),
                },
                candidate,
            )
        except ClientError as exc:
            last_exc = exc
            err_msg = str(exc)
            if "inference profile" in err_msg.lower() and candidate != candidates[-1]:
                continue
            raise

    raise last_exc


_BEDROCK_PENDING_MARKERS = (
    "operation not allowed",
    "currently being verified",
    "accessdeniedexception",
    "model access",
    "subscription",
)


def is_bedrock_account_pending_error(exc: Exception) -> bool:
    """Return True when Bedrock failure reflects account verification or model entitlement gating."""
    msg = str(exc).lower()
    return any(marker in msg for marker in _BEDROCK_PENDING_MARKERS)


def synthesize_bedrock_fallback(
    messages: List[Dict[str, str]],
    system_prompt: str,
    region: str,
    model_id: str,
    reason: str,
) -> Tuple[str, Dict[str, int], str]:
    """Synthesize a RAG-grounded Tier-1 fallback answer when live Bedrock is blocked on account verification."""
    last_user = next((m["content"] for m in reversed(messages) if m["role"] == "user"), "")
    banner = f"[SIMULATED Tier-1 Amazon Bedrock ({region}) — Live Bedrock pending AWS account verification]"

    if "AUTHORIZED CONTEXT:" in system_prompt:
        context_part = system_prompt.split("AUTHORIZED CONTEXT:", 1)[1].strip()
        if len(context_part) > 1400:
            context_part = context_part[:1400].rstrip() + "..."
        answer = (
            f"{banner}\n\n"
            f"Sanitized query: \"{last_user[:240]}\"\n\n"
            f"Authorized OpenSearch ACL context retrieved:\n{context_part}\n\n"
            f"Note: Live {model_id} inference in {region} will activate automatically once AWS finishes verifying the account ({reason[:120]})."
        )
    else:
        answer = (
            f"{banner}\n\n"
            f"No authorized enterprise documents matched the current user's security groups for this request.\n"
            f"Sanitized prompt received: \"{last_user[:240]}\"\n\n"
            f"Note: Live {model_id} inference in {region} will activate automatically once AWS finishes verifying the account ({reason[:120]})."
        )

    usage = {
        "prompt_tokens": max(32, len(system_prompt) // 4),
        "completion_tokens": max(24, len(answer) // 4),
    }
    return answer, usage, f"{model_id} (simulated-fallback)"


def call_cloudflare_workers_ai(
    messages: List[Dict[str, str]],
    system_prompt: str,
    account_id: str,
    api_token: str,
    model_id: str,
) -> Tuple[str, Dict[str, int], bool]:
    """
    Call Cloudflare Workers AI OpenAI-compatible endpoint directly.
    If credentials are not provided, returns a deterministic mock response labeled [SIMULATED].
    Returns (answer, usage, is_live).
    """
    if not account_id or account_id == "UNSET" or not api_token or api_token == "UNSET":
        last_user = next((m["content"] for m in reversed(messages) if m["role"] == "user"), "")
        simulated = (
            "[SIMULATED Tier-2 Cloudflare Workers AI — Set cloudflare_account_id & "
            "cloudflare_api_token in terraform.tfvars for live inference]\n\n"
            f"Processed your non-sensitive, PII-redacted query via Tier-2 policy ({model_id}).\n"
            f"Sanitized input received: \"{last_user[:180]}\""
        )
        return simulated, {"prompt_tokens": 64, "completion_tokens": 42}, False

    import httpx

    url = f"https://api.cloudflare.com/client/v4/accounts/{account_id}/ai/v1/chat/completions"
    payload_msgs = []
    if system_prompt:
        payload_msgs.append({"role": "system", "content": system_prompt})
    payload_msgs.extend(messages)

    with httpx.Client(timeout=30.0) as client:
        resp = client.post(
            url,
            headers={
                "Authorization": f"Bearer {api_token}",
                "Content-Type": "application/json",
            },
            json={
                "model": model_id,
                "messages": payload_msgs,
                "max_tokens": 700,
                "temperature": 0.2,
            },
        )
        resp.raise_for_status()
        data = resp.json()

    answer = data["choices"][0]["message"]["content"]
    usage = data.get("usage", {})
    return (
        answer,
        {
            "prompt_tokens": int(usage.get("prompt_tokens", 0)),
            "completion_tokens": int(usage.get("completion_tokens", 0)),
        },
        True,
    )
