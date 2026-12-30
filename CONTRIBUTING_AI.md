# AI-Assisted Engineering & 2-Stage PR Guide (`CONTRIBUTING_AI.md`)

This repository uses a **contract-first, gate-verified** workflow for human and AI contributors:

1. **Stage 1 PR — Contract & Spec *(Human-Reviewed, Small)*:** Define Terraform module interfaces (`variables.tf` / `outputs.tf`), API/JWT contracts, and failing security or invariant tests first.
2. **Stage 2 PR — Implementation *(Gate-Reviewed)*:** Implement behind approved contracts on a **clean branch/worktree** with bounded retry loops. Discard and re-prompt structurally tangled AI output rather than hand-patching slop.
3. **Executable Rules Over Prose:** Keep [`AGENTS.md`](AGENTS.md) short (`<= 120` lines, enforced by `tests/test_contract_invariants.py`). Convert recurring audit findings (`EC-F-*`) into automated invariant or pen-test checks.
4. **IaC Hygiene:** `infra/terraform/environments/prod-thailand/` must maintain **zero `.trivyignore`** entries at all times.
