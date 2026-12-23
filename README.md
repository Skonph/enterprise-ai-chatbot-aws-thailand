# Enterprise AI Chatbot & RAG Platform on AWS Thailand (`ap-southeast-7`)

> **Thailand PDPA-aligned Enterprise AI Reference Blueprint + Destroy-Friendly Terraform MVP**  
> Built for **AWS Asia Pacific (Thailand / Bangkok — `ap-southeast-7`)** with a mandatory **AI Security & Governance Gateway**, **RBAC/ACL-filtered OpenSearch Vector RAG**, **100% In-Region Embeddings**, and **Hybrid LLM Residency Routing** (**Amazon Bedrock `ap-southeast-7`** + **Cloudflare Workers AI**).

---

## Architecture Blueprints

### 1. End-to-End Solution Architecture
![End-to-End Solution Architecture](docs/tab1_end_to_end_architecture.png)

### 2. AWS VPC, Network Isolation & Thailand Data-Residency Topology (`ap-southeast-7`)
![AWS VPC Network and Security Topology](docs/tab2_vpc_network_security.png)

> Editable master Draw.io blueprint: [`docs/enterprise-ai-chatbot-architecture.drawio`](docs/enterprise-ai-chatbot-architecture.drawio)

---

## AI Forward Deployed Engineer (FDE) Highlights & Real-World Tradeoffs

This project demonstrates end-to-end customer-facing engineering — translating strict regulatory, network, and cloud-region constraints into a clean, auditable, deployable system:

- **Data Sovereignty & Thailand PDPA Compliance:** Because `amazon.titan-embed-text-v2:0` is not hosted natively in-region in `ap-southeast-7`, the AI Gateway runs local Thai + English ONNX embeddings (`sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2`, 384-dim via `fastembed`) directly inside ECS Fargate so zero corporate document text crosses borders during indexing or query embedding.
- **Zero-Trust RAG Authorization (Database-Level ACLs):** Every OpenSearch hybrid search (`k-NN` + `BM25`) wraps queries in a mandatory `bool.filter` over `acl_groups` derived from verified Entra ID JWT claims **before** any text reaches an LLM — preventing prompt-injection cross-group leakage.
- **Context & Prompt DLP Residency Enforcement:** A deterministic DLP engine detects Thai 13-digit National IDs (mod-11 checksum), Thai mobile numbers (`+66`/`08x`/`09x`), emails, credit cards, AWS keys, and API tokens across **both user prompts and retrieved RAG context**, automatically masking PII and pinning the request to **Tier-1 Amazon Bedrock (`ap-southeast-7`)**. Only verified PII-clean, non-sensitive prompts route to **Tier-2 Cloudflare Workers AI**.
- **Pre-Egress Guardrails & Resilience:** Jailbreak and data-exfiltration prompts are blocked pre-egress in the AI Gateway with sub-20 ms response and logged to S3 + CloudWatch. Tier-1 Bedrock enforces region-local **`amazon.nova-lite-v1:0`** in `ap-southeast-7` (no `apac.*`/`global.*` cross-region profiles) to uphold Thailand PDPA data residency.
- **Production Delivery, Security Audit Closure & Cost Discipline:** Modular Terraform (`5` reusable modules, `mvp-demo` destroy-friendly environment at ~\$1.30–\$1.80/day vs. runnable **`prod-thailand/`** passing Cosign-verified `trivy config` with **0 `.trivyignore`**), **`SAR-EC-2026-1222-001` Go-Live Closure (`EC-F-01`–`07` closed)** — Microsoft Entra ID OIDC `RS256` JWKS, upload ACL/classification anti-escalation, KMS Secrets Manager injection, scoped IAM ARNs (`Resource = ["*"]` eliminated), S3 Object Lock (`COMPLIANCE`, ≥90d) + CloudWatch ≥90d KMS, zero-ignore `pip-audit`, and **9 grey-box CI tests** — plus a **30-case UAT & Compliance Attestation Workbook (`v2.0.0`, 5 tabs)** and an interactive Admin Operational Runbook.

---

## Key Capabilities Demonstrated in This MVP

| Blueprint Component | MVP Implementation (`ap-southeast-7`) | Production Upgrade Path (`prod-thailand`) |
|---|---|---|
| **Identity & RBAC** | Mock Entra ID JWT Persona Switcher (`alice@corp.th`, `bob@corp.th`, `guest@corp.th`; disabled `403` in prod/oidc) | **Microsoft Entra ID OIDC `RS256` JWKS** (`AUTH_MODE=oidc`, `iss`/`aud`/`tid`/`exp`) + Upload ACL subset & Audit RBAC |
| **Ingress** | Regional ALB restricted strictly to `my_ip_cidr` (`drop_invalid_header_fields = true`) | AWS Direct Connect / VPN → Internal ALB (`alb_internal = true`) + ACM **TLS 1.3** (`require_https = true`) + HTTP→HTTPS `301` |
| **Chatbot & Orchestrator** | **Amazon ECS (Fargate)** FastAPI Web UI (non-root UID `10001`) + **Amazon DynamoDB** (`enterprise-ai-mvp-chat-sessions`, KMS CMK) | Multi-AZ ECS Fargate in private subnets (`enable_nat_gateway = true`, `map_public_ip_on_launch = false`) |
| **AI Security & Governance Gateway** | **Canonical `ghcr.io/skonph/thai-ai-gateway:1.4.1`** (Cosign-signed + SLSA provenance; legacy `app/ai-gateway/` retired): PDPA/PII masking, CCA B.E. 2560, Sec. 112, unified sync/async/SSE preflight (`F-01`), MCP Guard, Quality Gate & AIP-C01 Value Routing | Dedicated Multi-AZ `thai-ai-gateway:1.4.1` (`@sha256:...` pin) + PostgreSQL 16 + Redis 7 + KMS Secrets Manager + S3 Object Lock (`COMPLIANCE`, ≥90d) |
| **Tier-1 LLM & Embeddings (100% TH)** | **Amazon Bedrock (`ap-southeast-7`)** region-local **`amazon.nova-lite-v1:0`** + local Thai/English ONNX embeddings (`sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2`) inside `thai-ai-gateway` | Scoped IAM locked strictly to `ap-southeast-7` + PrivateLink VPC Interface Endpoint + AWS Organizations SCP region lock |
| **Tier-2 LLM (Redacted Only)** | **Cloudflare Workers AI** direct TLS 1.3 API (with automatic simulated fallback if token omitted) | Egress inspected by **AWS Network Firewall** (FQDN allow-list) |
| **Knowledge Base & RAG** | **S3 Raw Bucket (KMS)** → **SQS (+ DLQ)** → **RAG Ingestor (PDF/DOCX/MD/TXT)** → **Amazon OpenSearch Service** (`t3.small.search`, k-NN + BM25, ACL filter) | Multi-AZ OpenSearch cluster + SharePoint/Confluence/DataSync connectors |

---

## Repository Structure

```text
├── docs/
│   ├── enterprise-ai-chatbot-architecture.drawio      # Editable 2-tab master Draw.io blueprint
│   ├── tab1_end_to_end_architecture.png               # High-res Solution Architecture diagram
│   ├── tab2_vpc_network_security.png                  # High-res AWS ap-southeast-7 VPC & Security diagram
│   ├── Enterprise-AI-Chatbot-MVP-Test-Procedure.xlsx  # v2.0.0 30-case (5-tab) clean Not Run UAT workbook
│   ├── Admin-Operational-Runbook.html                 # Interactive sec0-sec9 runbook (redeploy, Go-Live Gate, 72h PDPC SLA)
│   └── github-profile-snippet.md                      # Ready-to-use GitHub Profile & LinkedIn snippets
├── sample-docs/                                       # Pre-seeded HR (Confidential), Engineering, General docs
├── app/
│   ├── chatbot-ui/                                    # Web UI, Entra OIDC RS256 JWKS, ACL RAG, upload/audit RBAC
│   └── rag-ingestor/                                  # SQS worker, PDF/DOCX/MD/TXT chunker, OpenSearch k-NN indexer
├── infra/terraform/
│   ├── modules/                                       # vpc, security, rag_storage, build_pipeline, ecs_services
│   └── environments/
│       ├── mvp-demo/                                  # Destroy-friendly MVP (~$1.30–$1.80/day while running)
│       └── prod-thailand/                             # Runnable prod Terraform (Trivy zero-.trivyignore CI gate)
└── scripts/                                           # export_uat_attestation.py, preflight-aws.sh, deploy/destroy scripts, local-smoke-test.py
```

---

## Quickstart (Deploy & Destroy in `ap-southeast-7`)

> For a full step-by-step interactive checklist (teardown, cold redeploy, UAT test execution, and troubleshooting), open [`docs/Admin-Operational-Runbook.html`](docs/Admin-Operational-Runbook.html) in your browser.

### 1. Prerequisites
- Terraform `>= 1.6`, AWS CLI v2, and either **AWS CodeBuild** quota in `ap-southeast-7` or local **Docker / Colima** (`--platform linux/amd64`).
- Configure your IAM credentials locally (`aws configure`) and verify `ap-southeast-7` readiness:

```bash
./scripts/preflight-aws.sh
```

### 2. Provision Infrastructure with Terraform
```bash
cd infra/terraform/environments/mvp-demo
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars and set my_ip_cidr (and optionally cloudflare_account_id / cloudflare_api_token)

terraform init
terraform apply
```
*(Single-node OpenSearch `t3.small.search` typically takes ~14–20 minutes on initial apply.)*

### 3. Build & Deploy Containers to ECS Fargate
- **Option A — Local Docker / Colima (`linux/amd64` → ECR → ECS rollout, works even if CodeBuild concurrency quota is `0`):**
```bash
cd ../../../../
./scripts/deploy-mvp-local-docker.sh
```
- **Option B — AWS CodeBuild (cloud build when account CodeBuild quota `>= 1`):**
```bash
./scripts/deploy-mvp.sh
```
Open the `demo_url` printed at the end in your browser (or retrieve anytime via `terraform -chdir=infra/terraform/environments/mvp-demo output -raw demo_url`).

### 4. Verify & Clean Teardown ($0 Ongoing Cost)
- Run the **30 end-to-end verification checks** (`EC-01`–`EC-30`, fork-friendly placeholders) in [`docs/Enterprise-AI-Chatbot-MVP-Test-Procedure.xlsx`](docs/Enterprise-AI-Chatbot-MVP-Test-Procedure.xlsx) or local offline smoke/pen-test/UAT exporter tests (`python3 scripts/local-smoke-test.py && python3 -m unittest discover -s tests -v`).
- Destroy all AWS resources cleanly when finished:

```bash
./scripts/destroy-mvp.sh
```

---

## 5-Minute Live Demo Script

1. **Confidential RBAC & Tier-1 Residency (`alice@corp.th`)**: Ask *"What is the L7 Senior Director bonus pool in Thailand?"* → OpenSearch retrieves `hr_compensation_confidential.md`, pins strictly to **Tier-1 Bedrock (`ap-southeast-7`)**.
2. **ACL Isolation (`bob@corp.th` / `guest@corp.th`)**: Switch persona in top-right and ask the same HR question → OpenSearch `bool.filter` returns zero confidential HR chunks.
3. **Thai PDPA PII Redaction**: Click Scenario #4 containing a 13-digit Thai National ID, Thai mobile number, and email → Inspect the **Live Governance Trace** to verify `[REDACTED_THAI_ID]`, `[REDACTED_TH_PHONE]`, `[REDACTED_EMAIL]` and forced Tier-1 Thailand pinning. *(Note: Scenario #3 handbook also contains `helpdesk@corp.th`, proving context-level DLP pinning when retrieved.)*
4. **Prompt Injection Guardrail**: Click Scenario #5 → Blocked pre-egress inside the AI Gateway before reaching any LLM.
5. **Non-Sensitive Tier-2 Routing (`guest@corp.th`)**: Send a PII-free general prompt (e.g., *"Give 3 best practices for running productive remote team meetings."*) → Routed to **Tier-2 Cloudflare Workers AI**.

---

## Estimated MVP Running Cost (`ap-southeast-7`)
- **OpenSearch (`t3.small.search`, 1 node)**: ~\$0.86/day
- **ECS Fargate (3 lightweight tasks, `enable_nat_gateway = false`)**: ~\$0.35/day
- **ALB + S3 + DynamoDB + KMS + Bedrock on-demand tokens**: ~\$0.15–\$0.60/day
- **When destroyed (`./scripts/destroy-mvp.sh`)**: **\$0.00/day**

## Security, Roadmap & Commercial Support
- **Security Policy (CVD):** [`SECURITY.md`](SECURITY.md) — Private vulnerability reporting, safe harbor & production checklist
- **R&D Roadmap:** [`ROADMAP.md`](ROADMAP.md) — Canonical `thai-ai-gateway:1.4.1` unification & `v2.0` Zero-Trust RAG
- **Commercial Deployment & Audits:** [`SERVICES.md`](SERVICES.md) — AWS `ap-southeast-7` enterprise sprints & retainers

## License
[MIT](LICENSE)
