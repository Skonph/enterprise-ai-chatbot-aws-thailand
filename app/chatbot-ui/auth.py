"""
Mock Enterprise IdP (Entra ID OIDC) JWT issuer and validator for MVP demo.
Replace with real Microsoft Entra ID OIDC JWKS validation for production.
"""

import os
import time
from typing import Any, Dict, List

import jwt
from fastapi import HTTPException

JWT_SECRET = os.getenv("JWT_SECRET", "mvp-demo-entra-mock-secret-change-in-prod")
JWT_ALG = "HS256"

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
    token = jwt.encode(payload, JWT_SECRET, algorithm=JWT_ALG)
    return {"access_token": token, "token_type": "Bearer", "user": persona}


def verify_token(authorization: str) -> Dict[str, Any]:
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Missing Bearer token")
    token = authorization.split(" ", 1)[1].strip()
    try:
        return jwt.decode(token, JWT_SECRET, algorithms=[JWT_ALG], options={"verify_iss": False})
    except jwt.PyJWTError as exc:
        raise HTTPException(status_code=401, detail=f"Invalid token: {exc}")
