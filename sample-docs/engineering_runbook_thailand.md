---
doc_id: eng-runbook-ap-southeast-7
title: AWS Thailand (ap-southeast-7) Enterprise AI Platform Runbook
classification: internal
acl_groups: ["engineering"]
---

# AWS Thailand (`ap-southeast-7`) Enterprise AI Platform Runbook

> **Classification:** INTERNAL ENGINEERING — Accessible to `engineering` Entra ID Security Group.

## 1. Regional Hosting & Residency Controls
- All primary application workloads (`chatbot-ui`, `ai-gateway`, `rag-ingestor`) run on **Amazon ECS (Fargate)** in **`ap-southeast-7` (Asia Pacific - Thailand / Bangkok)**.
- Vector indexes and hybrid search (k-NN + BM25) run on **Amazon OpenSearch Service** in `ap-southeast-7` with KMS CMK encryption at rest and Fine-Grained Access Control (FGAC).
- Embeddings are generated locally in `ap-southeast-7` inside the AI Gateway (`sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2` ONNX) so zero corporate knowledge base text crosses borders during indexing.

## 2. Hybrid LLM Routing & Incident Triage
- **Tier-1 (100% Thailand):** Amazon Bedrock (`amazon.nova-lite-v1:0`) in `ap-southeast-7` handles confidential prompts and prompts containing detected PII/PDPA data.
- **Tier-2 (Non-Sensitive Only):** Cloudflare Workers AI handles non-sensitive, PII-redacted general prompts via TLS 1.3 directly from the AI Gateway.
- **On-Call Incident Escalation:** If OpenSearch JVM memory pressure exceeds 85%, scale the domain or flush unused indices; if AI Gateway DLP redaction triggers spike >50/min, inspect CloudWatch `/ecs/enterprise-ai-gateway` and S3 WORM audit logs.
