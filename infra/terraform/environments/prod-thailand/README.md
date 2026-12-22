# Production Environment (`ap-southeast-7` Thailand Full Residency)

This directory contains **runnable, Trivy-verified Terraform (`providers.tf`, `variables.tf`, `main.tf`, `outputs.tf`)** implementing the production hardening deltas compared to `environments/mvp-demo/`. CI scans `infra/terraform/environments/prod-thailand` with **zero `.trivyignore` exceptions**.

| Control | `mvp-demo` (Cost-Optimized Demo) | `prod-thailand` (Go-Live Baseline) |
|---|---|---|
| **Identity** | Mock Entra ID JWT Persona Switcher | Microsoft Entra ID OIDC **`RS256` JWKS** (`AUTH_MODE=oidc`, `iss`/`aud`/`tid`/`exp`) |
| **AI Gateway** | Canonical `ghcr.io/skonph/thai-ai-gateway:1.4.1` (legacy stub retired) | Canonical **`ghcr.io/skonph/thai-ai-gateway:1.4.1`** (Cosign-signed + SLSA provenance + `@sha256:...` pin) |
| **Secrets** | KMS-encrypted Secrets Manager (`recovery_window = 0`) | KMS-encrypted Secrets Manager (`recovery_window = 30`), injected via ECS `secrets` (`valueFrom`) |
| **IAM Least Privilege** | Scoped bucket/table/queue/CMK ARNs + `ap-southeast-7` Bedrock | Scoped bucket/table/queue/CMK ARNs + `ap-southeast-7` Bedrock (zero `Resource = ["*"]`) |
| **Ingress** | Regional ALB restricted to `my_ip_cidr` | Internal ALB (`alb_internal = true`) + ACM **TLS 1.3** (`require_https = true`) + HTTP→HTTPS `301` |
| **Subnets & NAT** | `enable_nat_gateway = false` | `enable_nat_gateway = true` + `map_public_ip_on_launch = false` + `restrict_sg_egress = true` |
| **OpenSearch** | Single-node `t3.small.search` | Multi-AZ (`opensearch_az_count = 2`, `m6g.large.search`) across `ap-southeast-7a` & `7b` |
| **Audit Logs** | KMS S3 Bucket + 7d CloudWatch | **S3 Object Lock (`COMPLIANCE`, ≥ 90d)** + Versioning + CloudWatch ≥ 90d KMS-encrypted (CCA B.E. 2560 Sec. 26) |
| **Build Pipeline** | KMS-encrypted `build_source` S3 & ECR | KMS-encrypted `build_source` S3 & ECR (`force_destroy = false`, scoped CodeBuild log ARN) |
| **Org Guardrail** | IAM role scoped to `ap-southeast-7` | Add AWS Organizations SCP denying non-`ap-southeast-7` & `apac.*`/`global.*` Bedrock profiles |

> **Additional Enterprise Add-Ons:** Layer AWS WAFv2, PrivateLink Interface Endpoints (`bedrock-runtime`, `secretsmanager`, `kms`, `sqs`, `logs`, `ecr`, `sts`), and AWS Network Firewall FQDN allow-lists (`api.cloudflare.com`, `login.microsoftonline.com`) in your landing-zone account per customer networking standards.
