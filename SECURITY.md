# Security Policy

## Supported Versions

Active security updates, architecture blueprints, and Terraform modules target the `main` branch.

| Version / Branch | Supported |
| --- | --- |
| `main` | Yes |
| Earlier snapshots | No — upgrade to latest `main` |

## Reporting a Vulnerability

**Please do not open a public GitHub Issue for an unpatched security vulnerability.** Report privately via:

1. **GitHub Private Security Advisory (Recommended):** [`https://github.com/Skonph/enterprise-ai-chatbot-aws-thailand/security/advisories/new`](https://github.com/Skonph/enterprise-ai-chatbot-aws-thailand/security/advisories/new)
2. **Email:** `skonph@gmail.com`

**Response Target:** We aim to acknowledge responsible reports within **48 hours** and target a critical fix within **7 days** before coordinated disclosure.

## Scope & Safe-Harbor Transparency

This repository operates a **community Coordinated Vulnerability Disclosure (CVD)** program.
- There is **no formal third-party external penetration test or cash bug bounty program yet**; disclosures are triaged directly by the maintainers.
- Good-faith testing against your own AWS sandbox / local deployments is welcome.
- **In scope:** Thailand PDPA data-residency escapes (`ap-southeast-7`), OpenSearch `bool.filter` ACL cross-group leakage, prompt/context DLP bypasses, IAM/Terraform least-privilege misconfigurations, and container supply-chain issues.

## Production Security Checklist

Before deploying beyond `mvp-demo`:
- Replace the mock Entra ID JWT persona switcher with real **Microsoft Entra ID OIDC + JWKS** cryptographic verification (scheduled in `v2.0`).
- Route inference through canonical **`ghcr.io/skonph/thai-ai-gateway:1.4.0`** (Sprint 4 unification).
- Restrict ALB ingress via AWS WAF / VPN / Direct Connect and enable KMS CMK, PrivateLink endpoints, and S3 Object Lock (WORM).
