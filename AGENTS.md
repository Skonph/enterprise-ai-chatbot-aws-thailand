# AGENTS.md — `enterprise-ai-chatbot-aws-thailand`

Lean guide for human and AI contributors (`<= 90` lines; rules live in tests/CI).

## Architecture Map
- `app/chatbot-ui/` — Enterprise chat API & UI service (JWT/OIDC, RBAC, fail-closed prod auth).
- `app/rag-ingestor/` — Document ingestion & local Thai/English ONNX embeddings (`ap-southeast-7`).
- `infra/terraform/modules/` — Modular Terraform (`vpc`, `security`, `rag_storage`, `ecs_services`, `build_pipeline`).
- `infra/terraform/environments/prod-thailand/` — Production Thailand IaC (**0 `.trivyignore` allowed**).
- `infra/terraform/environments/mvp-demo/` — Destroy-friendly demo environment (`$0/day` when torn down).
- `scripts/` — `local-smoke-test.py` and UAT attestation exporters.
- `tests/` — Grey-box pen-tests, UAT export tests, and contract invariants.

## Hard Invariants (Enforced by CI & Tests)
1. **Zero `.trivyignore` in `prod-thailand/`:** Production Terraform must pass Trivy `CRITICAL,HIGH` cleanly.
2. **Module contracts:** Every Terraform module under `infra/terraform/modules/` defines `variables.tf` and `outputs.tf`.
3. **Fail-closed auth & Thailand residency:** Never enable mock auth in production; keep embeddings in-region (`ap-southeast-7`).
4. **Clean tree & bounded retries:** Start agent work on a clean branch/worktree; cap automated retry loops.
5. **No secrets or real customer docs in Git:** `gitleaks`, `bandit`, `pip-audit`, and `trivy` run on every push/PR.

## 2-Stage PR Workflow
See [CONTRIBUTING_AI.md](CONTRIBUTING_AI.md) — **PR 1:** Contract (`variables.tf`/`outputs.tf`, API schemas, failing tests). **PR 2:** Implementation (gate-reviewed).

## Local Verification Commands
```bash
python3 scripts/local-smoke-test.py
python3 -m unittest discover -s tests -v
```
