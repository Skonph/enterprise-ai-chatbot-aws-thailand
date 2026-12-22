#!/usr/bin/env python3
"""
Offline unit & integration smoke tests for:
  1. Canonical thai-ai-gateway residency & allowlist configuration (legacy stub retired)
  2. RAG multi-format chunker & sample-docs ACL frontmatter parsing
  3. Mock Entra ID JWT & RBAC persona verification (when PyJWT is available)
"""

import os
import sys

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(ROOT_DIR, "app", "rag-ingestor"))

from chunker import prepare_document_chunks  # noqa: E402


def test_canonical_gateway_residency_config():
    legacy_dir = os.path.join(ROOT_DIR, "app", "ai-gateway")
    assert not os.path.exists(legacy_dir), "Deprecated app/ai-gateway/ stub must be retired"

    main_path = os.path.join(ROOT_DIR, "app", "chatbot-ui", "main.py")
    with open(main_path, "r", encoding="utf-8") as fh:
        src = fh.read()
    assert "apac." not in src, "Cross-region apac.* Bedrock profile found in chatbot-ui/main.py"
    assert "ALLOWED_CLASSIFICATIONS" in src
    assert "UPLOAD_ALLOWED_GROUPS" in src
    assert "AUDIT_ALLOWED_GROUPS" in src
    assert "/v1/admin/compliance/traffic-logs" in src
    assert "/v1/audit" not in src, "Unauthenticated /v1/audit fallback must remain removed"

    ecs_vars_path = os.path.join(
        ROOT_DIR, "infra", "terraform", "modules", "ecs_services", "variables.tf"
    )
    with open(ecs_vars_path, "r", encoding="utf-8") as fh:
        ecs_vars = fh.read()
    assert "ghcr.io/skonph/thai-ai-gateway:1.4.1" in ecs_vars
    assert "amazon.nova-lite-v1:0" in ecs_vars
    assert "apac.amazon.nova-lite-v1:0" not in ecs_vars
    print("PASS: test_canonical_gateway_residency_config")


def test_sample_docs_chunking():
    sample_dir = os.path.join(ROOT_DIR, "sample-docs")
    expected = {
        "hr_compensation_confidential.md": (["hr-confidential"], "confidential"),
        "engineering_runbook_thailand.md": (["engineering"], "internal"),
        "company_general_handbook.md": (["all-employees"], "public"),
    }
    for fname, (exp_acl, exp_cls) in expected.items():
        path = os.path.join(sample_dir, fname)
        with open(path, "rb") as f:
            raw = f.read()
        chunks = prepare_document_chunks(fname, raw)
        assert len(chunks) >= 1, f"No chunks extracted from {fname}"
        assert chunks[0]["acl_groups"] == exp_acl, f"{fname} ACL mismatch: {chunks[0]['acl_groups']}"
        assert chunks[0]["classification"] == exp_cls, f"{fname} class mismatch: {chunks[0]['classification']}"
    print("PASS: test_sample_docs_chunking")


def test_mock_entra_auth_if_available():
    try:
        import jwt  # noqa: F401
    except ImportError:
        print("SKIP: test_mock_entra_auth (PyJWT not installed in local Python)")
        return
    sys.path.insert(0, os.path.join(ROOT_DIR, "app", "chatbot-ui"))
    from auth import issue_mock_entra_token, list_personas, verify_token

    personas = list_personas()
    assert len(personas) == 3
    tok = issue_mock_entra_token("alice@corp.th")
    claims = verify_token(f"Bearer {tok['access_token']}")
    assert "hr-confidential" in claims["groups"]
    print("PASS: test_mock_entra_auth")


if __name__ == "__main__":
    test_canonical_gateway_residency_config()
    test_sample_docs_chunking()
    test_mock_entra_auth_if_available()
    print("\nALL SMOKE TESTS PASSED.")
