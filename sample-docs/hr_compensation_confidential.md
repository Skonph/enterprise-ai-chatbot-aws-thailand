---
doc_id: hr-comp-2026-th
title: Thailand Executive Compensation & PDPA HR Policy (CONFIDENTIAL)
classification: confidential
acl_groups: ["hr-confidential"]
---

# Thailand Executive Compensation & PDPA HR Policy (2026)

> **Classification:** CONFIDENTIAL — Restricted to `hr-confidential` Entra ID Security Group.

## 1. Executive Bonus & Retention Schedule (Thailand HQ)
- Annual performance bonus pool for Bangkok Senior Directors (Band L7) is **22% to 28% of base salary**, disbursed every February.
- Retention RSU vesting follows a **4-year schedule (25% cliff after Year 1, 6.25% quarterly thereafter)**.
- Relocation allowance for Bangkok regional transfers is capped at **THB 180,000** net.

## 2. Thailand PDPA Employee Data Handling Rules
- Employee Thai National ID numbers (13-digit Citizen ID), bank account details, and medical leave records are **Sensitive Personal Data** under Thailand PDPA Section 26.
- Any AI prompt referencing employee compensation or containing a Thai National ID **MUST NOT leave AWS `ap-southeast-7` (Bangkok)** and must be routed strictly to **Tier-1 Amazon Bedrock (`ap-southeast-7`)** with DLP masking applied to raw PII before audit logging.
- HR data retention is **5 years post-termination** in KMS-encrypted storage within Thailand.
