# Production Reference Configuration (`ap-southeast-7` Thailand Full Residency)

This directory documents the production hardening deltas compared to `environments/mvp-demo/`:

| Control | `mvp-demo` (Cost-Optimized Demo) | `prod-thailand` (Full Blueprint Parity) |
|---|---|---|
| **Identity** | Mock Entra ID JWT Persona Switcher | Microsoft Entra ID OIDC / SAML 2.0 + MFA + Conditional Access |
| **AI Gateway** | Legacy `app/ai-gateway/` (deprecated) | Canonical **`ghcr.io/skonph/thai-ai-gateway:1.4.1`** (Cosign-signed + SLSA provenance + PostgreSQL 16 + Redis 7) |
| **Ingress** | Regional ALB restricted to `my_ip_cidr` (`AVD-AWS-0053`/`0054` ignored in `mvp-demo`) | AWS Direct Connect (Bangkok) + VPN → Internal ALB (`alb_internal = true`) + ACM TLS 1.3 (`alb_certificate_arn`) + AWS WAF |
| **Subnets & NAT** | `enable_nat_gateway = false` (`AVD-AWS-0104`/`0164` ignored in `mvp-demo`) | `enable_nat_gateway = true` (Multi-AZ) + private ECS subnets (`assign_public_ip = false`) |
| **AWS API Access** | Gateway EPs (`s3`, `dynamodb`) | Add Interface EPs (`bedrock-runtime.ap-southeast-7`, `secretsmanager`, `kms`, `sqs`, `logs`, `ecr`, `sts`) |
| **Egress Control** | Security Groups | AWS Network Firewall (Stateful Default-Deny, FQDN allow-list: `api.cloudflare.com`, `login.microsoftonline.com`) |
| **OpenSearch** | Single-node `t3.small.search` | Multi-AZ `r6g.large.search` / `m6g.large.search` across `ap-southeast-7a` & `7b` + dedicated masters |
| **Audit Logs** | KMS S3 Bucket (`force_destroy = true`, `AVD-AWS-0132` build bucket) | S3 Object Lock (WORM Compliance Mode) + CMK on all buckets + CloudWatch SIEM export — **retires all 5 `.trivyignore` entries (`F-06`)** |
| **Org Guardrail** | IAM role scoped to `ap-southeast-7` | AWS Organizations SCP locking region to `ap-southeast-7` & denying `apac.*` / `global.*` Bedrock profiles |
