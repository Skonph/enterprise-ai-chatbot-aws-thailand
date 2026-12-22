# DEPRECATED — Use Canonical `ghcr.io/skonph/thai-ai-gateway:1.4.1`

This embedded MVP `app/ai-gateway/` service is **deprecated as of Sprint 4** and retained temporarily **only** so offline legacy smoke tests (`scripts/local-smoke-test.py`) remain backwards-compatible while migrating.

**Canonical production image (Cosign-signed + SLSA Build Provenance):**
```text
ghcr.io/skonph/thai-ai-gateway:1.4.1
```

Repository: https://github.com/Skonph/thai-ai-gateway  
Release: https://github.com/Skonph/thai-ai-gateway/releases/tag/v1.4.1

What canonical `thai-ai-gateway v1.4.1` provides that this legacy stub lacks:
- Unicode/homoglyph/nested-encoding canonicalizer (`100%` evasion block) & unified sync/async/SSE preflight parity (`_preflight_screen_inbound()`, `F-01`)
- Bilingual Thai PDPA, CCA B.E. 2560 (Sec. 5–16, Sec. 15 takedowns, Sec. 26 SHA-256 chain) & Criminal Code Sec. 112 guardrails
- MCP Tool Guard & HITL approval gates + Frontier Threat Rule Packs (CBRN / PQC HNDL)
- Signed 7-framework Compliance Evidence Reports & Closed-Loop Remediation
- Pre-Client `[1]..[K]` Quality Gate & AIP-C01 Domain 4 Pareto Value Auto-Routing
- Pluggable PostgreSQL 16 + Redis 7 distributed state (`[prod]` extra) & `100/100` eval gate
