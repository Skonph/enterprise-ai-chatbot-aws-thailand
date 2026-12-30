## PR Type (2-Stage Contract-First Workflow)
- [ ] **Stage 1 — Contract / Spec** (`variables.tf`/`outputs.tf`, schemas, failing tests — human-reviewed)
- [ ] **Stage 2 — Implementation** (clean branch behind approved contract — gate-reviewed)
- [ ] **Bugfix / Security Patch** (surgical fix + regression test)

## Summary
- 

## Verification Checklist
- [ ] Started from a clean branch/worktree (zero secrets or `.env` staged)
- [ ] `infra/terraform/environments/prod-thailand/` has **0 `.trivyignore`** files
- [ ] `python3 scripts/local-smoke-test.py` & `python3 -m unittest discover -s tests -v` pass
- [ ] CI `va-and-pentest` (`gitleaks`, `bandit`, `pip-audit`, `trivy`) passes
