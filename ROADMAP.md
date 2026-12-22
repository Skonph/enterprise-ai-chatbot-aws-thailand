# Roadmap (`enterprise-ai-chatbot-aws-thailand`)

Aligned with the **A/B-Grounded Production-Hardening Plan** to keep this AWS Thailand (`ap-southeast-7`) RAG platform unified with canonical `thai-ai-gateway`.

---

## Horizon 1 — Trust Baseline & Gateway Unification *(Active)*

### Sprint 1 — Trust Baseline
- [x] `SECURITY.md`, `ROADMAP.md`, `SERVICES.md`

### Sprint 4 — Canonical Gateway Unification
- [x] Route `app/chatbot-ui/`, `app/rag-ingestor/`, and `infra/terraform/modules/ecs_services/` inference through canonical **`ghcr.io/skonph/thai-ai-gateway:1.4.1`** (with `alb_internal` + ACM TLS 1.3 conditional listener & `prod-thailand` hardening deltas)
- [x] Deprecate duplicated legacy `app/ai-gateway/` (`DEPRECATED.md` + deprecation notice; unlocking MCP Guard, Quality Gate citations, Compliance Reporting, and AIP-C01 Pareto Value Routing)
- [ ] Verify 18-case UAT workbook in a live AWS `ap-southeast-7` deployment with `0` regressions

---

## Horizon 2 — Production Zero-Trust RAG (`v2.0`, Stage-Gated)

> Triggered by `>= 2` paid Track 1 enterprise engagements.

- Replace mock persona switcher with real **Microsoft Entra ID OIDC + JWKS** (`AUTH_MODE=oidc|demo`)
- Add **Thai-aware semantic chunking (`PyThaiNLP`)** and **Cross-Encoder Reranking** (`BGE-M3` or Amazon Bedrock Rerank)
- Incremental **S3 / SharePoint CDC** handling document deletions and ACL updates in near real time
- Automated **RAGAS Faithfulness (`>= 0.85`) & Context-Recall CI** + Terraform **`tflint` / `checkov`** gates
