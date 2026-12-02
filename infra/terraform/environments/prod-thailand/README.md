# Production Reference Configuration (`ap-southeast-7` Thailand Full Residency)

This directory documents the production hardening deltas compared to `environments/mvp-demo/`:

| Control | `mvp-demo` (Cost-Optimized Demo) | `prod-thailand` (Full Blueprint Parity) |
|---|---|---|
| **Identity** | Mock Entra ID JWT Persona Switcher | Microsoft Entra ID OIDC / SAML 2.0 + MFA + Conditional Access |
| **Ingress** | Regional ALB restricted to `my_ip_cidr` | AWS Direct Connect (Bangkok) + VPN → Internal ALB + AWS WAF |
| **Subnets & NAT** | `enable_nat_gateway = false` | `enable_nat_gateway = true` (Multi-AZ) + private ECS subnets (`assign_public_ip = false`) |
| **AWS API Access** | Gateway EPs (`s3`, `dynamodb`) | Add Interface EPs (`bedrock-runtime.ap-southeast-7`, `secretsmanager`, `kms`, `sqs`, `logs`, `ecr`, `sts`) |
| **Egress Control** | Security Groups | AWS Network Firewall (Stateful Default-Deny, FQDN allow-list: `api.cloudflare.com`, `login.microsoftonline.com`) |
| **OpenSearch** | Single-node `t3.small.search` | Multi-AZ `r6g.large.search` / `m6g.large.search` across `ap-southeast-7a` & `7b` + dedicated masters |
| **Audit Logs** | KMS S3 Bucket (`force_destroy = true`) | S3 Object Lock (WORM Compliance Mode) + CloudWatch SIEM export |
| **Org Guardrail** | IAM role scoped to `ap-southeast-7` | AWS Organizations SCP locking region to `ap-southeast-7` & denying `apac.*` / `global.*` Bedrock profiles |
