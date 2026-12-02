# AI Forward Deployed Engineer (FDE) Showcase — GitHub & LinkedIn Copy

Use the blocks below to feature **`Skonph/enterprise-ai-chatbot-aws-thailand`** on your GitHub profile ([`https://github.com/Skonph/Skonph`](https://github.com/Skonph/Skonph)) and link it cleanly from your LinkedIn profile.

---

## Option A — Full `Skonph/Skonph` GitHub Profile `README.md` (Recommended if starting fresh or refreshing your profile)

```markdown
# Hi, I'm Skonph — Enterprise AI Architect & AI Forward Deployed Engineer (FDE)

I design and deploy **production-grade Enterprise AI & RAG architectures** on AWS — bridging executive architecture blueprints, strict data sovereignty/PDPA security controls, Terraform IaC, and hands-on Python/container delivery.

- **Portfolio Focus:** Enterprise AI Gateways, Zero-Trust RAG (RBAC/ACL), Hybrid Cloud/Edge LLM Routing, AWS Landing Zones (`ap-southeast-7` Thailand & APAC)
- **Reach me:** [LinkedIn](https://www.linkedin.com/in/skonph/) • **Email:** `skonph@gmail.com`

---

## Flagship AI FDE Reference Project: Enterprise AI Chatbot & RAG Governance Platform (AWS Thailand `ap-southeast-7`)

**Repository:** [Skonph/enterprise-ai-chatbot-aws-thailand](https://github.com/Skonph/enterprise-ai-chatbot-aws-thailand)

A complete **Executive Architecture Blueprint + Destroy-Friendly Terraform MVP** solving real enterprise adoption blockers in regulated APAC environments:

![End-to-End Enterprise AI Architecture](https://raw.githubusercontent.com/Skonph/enterprise-ai-chatbot-aws-thailand/main/docs/tab1_end_to_end_architecture.png)

### What This Project Proves (FDE & Enterprise Architecture)
- **End-to-End Customer Delivery:** Goes from editable 2-tab executive blueprints ([Draw.io](https://github.com/Skonph/enterprise-ai-chatbot-aws-thailand/blob/main/docs/enterprise-ai-chatbot-architecture.drawio)) to 5 modular Terraform modules, 3 containerized FastAPI microservices on ECS Fargate, an 18-case Excel UAT workbook, and an interactive HTML Admin Runbook.
- **Zero-Trust RBAC + Database-Level RAG Isolation:** Entra ID JWT claims enforce OpenSearch `bool.filter` ACLs (`hr-confidential`, `engineering`, `all-employees`) *before* retrieval context ever reaches an LLM.
- **Thailand PDPA Data Sovereignty & Context DLP:** Runs local Thai + English ONNX embeddings (`paraphrase-multilingual-MiniLM-L12-v2`) inside `ap-southeast-7` (since Titan Embeddings is unavailable natively in `ap-southeast-7`), validates 13-digit Thai National IDs via mod-11 checksum, masks PII/secrets in both prompts and retrieved RAG context, and blocks prompt injections pre-egress.
- **Hybrid Cost vs. Residency Routing:** Pins confidential/PII workloads to **Amazon Bedrock (`ap-southeast-7`)** while safely offloading verified PII-free traffic to **Cloudflare Workers AI**.

### Core Stack
`Terraform` • `Amazon Bedrock (ap-southeast-7)` • `Amazon OpenSearch Service (k-NN + BM25)` • `Amazon ECS (Fargate)` • `FastAPI` • `ONNX / FastEmbed` • `Cloudflare Workers AI` • `AWS KMS / Secrets Manager / S3 / SQS / DynamoDB`

> Direct artifacts inside the repo:  
> [End-to-End & VPC Blueprints](https://github.com/Skonph/enterprise-ai-chatbot-aws-thailand/tree/main/docs) • [Terraform Modules](https://github.com/Skonph/enterprise-ai-chatbot-aws-thailand/tree/main/infra/terraform) • [18-Case Test Workbook (.xlsx)](https://github.com/Skonph/enterprise-ai-chatbot-aws-thailand/blob/main/docs/Enterprise-AI-Chatbot-MVP-Test-Procedure.xlsx) • [Admin Operational Runbook](https://github.com/Skonph/enterprise-ai-chatbot-aws-thailand/blob/main/docs/Admin-Operational-Runbook.html)
```

---

## Option B — Compact "Featured Project" Drop-In Section (If you already have content in `Skonph/Skonph/README.md`)

```markdown
### Featured AI Architecture & FDE Project: Enterprise AI Chatbot & RAG Governance Platform (AWS `ap-southeast-7`)

A production-aligned **Enterprise AI Reference Architecture & Deployable Terraform MVP** built for **Thailand PDPA residency**, **Zero-Trust OpenSearch ACL RAG**, **Thai PII DLP redaction**, and **hybrid Bedrock + Cloudflare Workers AI routing**.

- **Repository:** [Skonph/enterprise-ai-chatbot-aws-thailand](https://github.com/Skonph/enterprise-ai-chatbot-aws-thailand)
- **Engineering Artifacts:** [Architecture Blueprints (Draw.io + PNG)](https://github.com/Skonph/enterprise-ai-chatbot-aws-thailand/tree/main/docs) | [Terraform IaC (5 Modules)](https://github.com/Skonph/enterprise-ai-chatbot-aws-thailand/tree/main/infra/terraform) | [18-Case UAT Test Plan (.xlsx)](https://github.com/Skonph/enterprise-ai-chatbot-aws-thailand/blob/main/docs/Enterprise-AI-Chatbot-MVP-Test-Procedure.xlsx) | [Admin Runbook](https://github.com/Skonph/enterprise-ai-chatbot-aws-thailand/blob/main/docs/Admin-Operational-Runbook.html)
- **Stack:** Terraform, AWS ECS Fargate, Amazon Bedrock (`ap-southeast-7`), Amazon OpenSearch Service (k-NN + BM25), FastAPI, Local ONNX Embeddings (`paraphrase-multilingual-MiniLM-L12-v2`), Cloudflare Workers AI
```

---

## Option C — LinkedIn "Featured" & Project Summary Copy (for AI FDE Recruiters)

Use this in your **LinkedIn Featured** card (URL: `https://github.com/Skonph/Skonph`) or **LinkedIn Projects** section:

**Title:**  
`Enterprise AI Chatbot & PDPA-Compliant RAG Governance Platform (AWS Thailand ap-southeast-7)`

**Summary:**  
> Designed and implemented a full-stack Enterprise AI & RAG reference architecture + destroy-friendly Terraform MVP tailored for regulated enterprises in Thailand (`ap-southeast-7`), demonstrating end-to-end **AI Forward Deployed Engineer (FDE)** execution from executive architecture design to deployable IaC, security guardrails, and UAT verification.
>
> • **Architecture & IaC:** 2-tab executive/VPC architecture blueprint + 5 modular Terraform modules (`VPC`, `KMS/IAM/Secrets`, `OpenSearch + S3 + SQS + DynamoDB`, `ECR/CodeBuild`, `ECS Fargate + Cloud Map + ALB`).  
> • **Zero-Trust RAG & Residency:** Solved regional embedding gaps by running bilingual Thai/English ONNX embeddings (`paraphrase-multilingual-MiniLM-L12-v2`) locally in-region inside `ap-southeast-7`, paired with OpenSearch document-level ACL filtering (`bool.filter`) mapped from Entra ID JWT claims.  
> • **AI Security & Hybrid Routing:** Implemented Thai National ID (mod-11 checksum), phone, email, and secret DLP redaction across both prompts and RAG context, pre-egress prompt-injection blocking, and dynamic policy routing between **Amazon Bedrock (`ap-southeast-7`)** and **Cloudflare Workers AI**.  
> • **Delivery & Governance Pack:** Includes an 18-case UAT verification workbook (`.xlsx`) and interactive Admin Operational Runbook (`.html`) for repeatable teardown and cold redeploy.
>
> Explore architecture, Terraform modules, and docs on my GitHub: https://github.com/Skonph/Skonph
