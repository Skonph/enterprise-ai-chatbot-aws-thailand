"""
Enterprise IdP (Microsoft Entra ID OIDC RS256 JWKS) and MVP demo JWT validator.
In production (`AUTH_MODE=oidc`), validates asymmetric RS256 tokens against
Microsoft Entra ID's discovery JWKS endpoint, enforcing `iss`, `aud`, `tid`, and `exp`.
"""

import os
import time
from functools import lru_cache
from typing import Any, Dict, List

import jwt
from fastapi import HTTPException

_DEFAULT_DEMO_SECRET = "mvp-demo-entra-mock-secret-change-in-prod"
JWT_ALG = "HS256"
EXPECTED_JWT_ISSUER = os.getenv("JWT_ISSUER", "https://mock-entra.corp.th/oidc/v2.0")


def _get_auth_mode() -> str:
    return os.getenv("AUTH_MODE", "").strip().lower()


def is_mock_auth_allowed() -> bool:
    """Disable passwordless mock Entra ID auth in production or when real OIDC mode is enabled."""
    env_mode = os.getenv("APP_ENV", os.getenv("ENVIRONMENT", "development")).strip().lower()
    auth_mode = _get_auth_mode()
    if env_mode in ("prod", "production") or auth_mode == "oidc":
        return False
    return True


def _resolve_jwt_secret() -> str:
    env_mode = os.getenv("APP_ENV", os.getenv("ENVIRONMENT", "development")).strip().lower()
    auth_mode = _get_auth_mode()
    secret = os.getenv("JWT_SECRET", "").strip()
    if env_mode in ("prod", "production") and auth_mode != "oidc":
        if not secret or secret == _DEFAULT_DEMO_SECRET:
            raise RuntimeError(
                "JWT_SECRET must be set to a strong non-default value when APP_ENV=production"
            )
        return secret
    return secret or _DEFAULT_DEMO_SECRET


JWT_SECRET = _resolve_jwt_secret()


@lru_cache(maxsize=4)
def _get_jwk_client(jwks_url: str) -> jwt.PyJWKClient:
    return jwt.PyJWKClient(jwks_url, cache_keys=True, lifespan=3600)


def _verify_entra_oidc_token(token: str) -> Dict[str, Any]:
    tenant_id = os.getenv("ENTRA_TENANT_ID", "").strip()
    client_id = os.getenv("ENTRA_CLIENT_ID", "").strip()
    if not tenant_id or not client_id:
        raise HTTPException(
            status_code=503,
            detail="ENTRA_TENANT_ID and ENTRA_CLIENT_ID must be configured when AUTH_MODE=oidc",
        )
    jwks_url = os.getenv(
        "ENTRA_JWKS_URL",
        f"https://login.microsoftonline.com/{tenant_id}/discovery/v2.0/keys",
    ).strip()
    expected_issuer = os.getenv(
        "ENTRA_ISSUER",
        f"https://login.microsoftonline.com/{tenant_id}/v2.0",
    ).strip()
    try:
        jwk_client = _get_jwk_client(jwks_url)
        signing_key = jwk_client.get_signing_key_from_jwt(token)
        claims = jwt.decode(
            token,
            signing_key.key,
            algorithms=["RS256"],
            issuer=expected_issuer,
            audience=client_id,
            options={
                "verify_iss": True,
                "verify_aud": True,
                "require": ["exp", "sub", "iss", "aud"],
            },
        )
    except jwt.PyJWKClientError as exc:
        raise HTTPException(status_code=503, detail=f"Entra ID JWKS lookup failed: {exc}")
    except jwt.PyJWTError as exc:
        raise HTTPException(status_code=401, detail=f"Invalid OIDC token: {exc}")
    if claims.get("tid") != tenant_id:
        raise HTTPException(status_code=401, detail="Token tenant mismatch")
    return claims

DEMO_PERSONAS: Dict[str, Dict[str, Any]] = {
    "alice@corp.th": {
        "email": "alice@corp.th",
        "name": "Alice Somboon",
        "role": "VP People & Operations (Confidential Access)",
        "department": "Human Resources",
        "groups": ["all-employees", "engineering", "hr-confidential"],
    },
    "bob@corp.th": {
        "email": "bob@corp.th",
        "name": "Bob Tanaka",
        "role": "Principal Cloud Architect (Engineering)",
        "department": "Platform Engineering",
        "groups": ["all-employees", "engineering"],
    },
    "guest@corp.th": {
        "email": "guest@corp.th",
        "name": "Somchai K.",
        "role": "General Staff (Standard Access)",
        "department": "Operations",
        "groups": ["all-employees"],
    },
}


def list_personas() -> List[Dict[str, Any]]:
    return list(DEMO_PERSONAS.values())


def issue_mock_entra_token(email: str) -> Dict[str, Any]:
    if not is_mock_auth_allowed():
        raise HTTPException(status_code=403, detail="Mock login disabled in production")
    persona = DEMO_PERSONAS.get(email)
    if not persona:
        raise HTTPException(status_code=404, detail=f"Unknown demo persona: {email}")
    now = int(time.time())
    payload = {
        "iss": "https://mock-entra.corp.th/oidc/v2.0",
        "sub": persona["email"],
        "name": persona["name"],
        "department": persona["department"],
        "groups": persona["groups"],
        "iat": now,
        "exp": now + 86400,
    }
    token = jwt.encode(payload, _resolve_jwt_secret(), algorithm=JWT_ALG)
    return {"access_token": token, "token_type": "Bearer", "user": persona}


def verify_token(authorization: str) -> Dict[str, Any]:
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Missing Bearer token")
    token = authorization.split(" ", 1)[1].strip()
    if _get_auth_mode() == "oidc":
        return _verify_entra_oidc_token(token)
    try:
        return jwt.decode(
            token,
            _resolve_jwt_secret(),
            algorithms=[JWT_ALG],
            issuer=EXPECTED_JWT_ISSUER,
            options={"verify_iss": True, "require": ["exp", "sub", "iss"]},
        )
    except RuntimeError as exc:
        raise HTTPException(status_code=503, detail=str(exc))
    except jwt.PyJWTError as exc:
        raise HTTPException(status_code=401, detail=f"Invalid token: {exc}")
