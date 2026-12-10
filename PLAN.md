# Multi-cloud term project: plan (draft)

Due: 13 Dec 2026 23:59. Today: 10 Dec. Video <= 10 min, README, no secrets.

## Idea (placeholder): "Study Notes"
Sign in with Entra, add study tasks, upload a PDF/image note. The upload
triggers a function that records metadata. Modest on purpose; the grade is
the architecture.

## Architecture
| Requirement | Cloud | Service |
|---|---|---|
| Web UI + GA4 event | Azure | Static Web Apps (free) |
| Backend API (validates Entra JWT) | Azure | Functions HTTP (Consumption) |
| Auth | Azure | Entra ID app registration |
| Secrets | Azure | Key Vault |
| Object storage (private) | AWS | S3, presigned upload URLs |
| Event function | AWS | Lambda on S3 ObjectCreated |
| Database | AWS | DynamoDB on-demand (free tier) |
| Cross-cloud call | both | API -> AWS via OIDC federation (no keys) |

Flow: browser -> Entra login -> Azure API (JWT checked) -> AWS STS web
identity -> presigned S3 URL / DynamoDB. S3 event -> Lambda -> writes
metadata to DynamoDB; Lambda also posts to an Azure API webhook, with its
shared secret in AWS Secrets Manager and Key Vault.
Note: Secrets Manager costs ~$0.40/month; acceptable, or use SSM
SecureString (free) if allowed by the rubric ("Secrets Manager" is only an
example).

## Repo layout
infra/azure (stack 1, state in Azure Storage), infra/aws (stack 2, state in
S3), app/{frontend,api,function}, .github/workflows (plan on PR, deploy on
merge, OIDC to both clouds).

## Manual / bootstrap (must be listed in README)
- Cloud accounts, budget alerts ($5) on both
- State backends (storage account, S3 bucket)
- GitHub OIDC trust roles for the first run
- GA4 property + measurement ID (not Terraform-able easily)

## Schedule
- Dec 10: accounts, budgets, bootstrap, Entra app, empty pipelines
- Dec 11: infra both stacks, API + upload flow, Lambda
- Dec 12: frontend + GA4, PR/merge pipeline run, README + diagram
- Dec 13: record video, `terraform destroy` after, submit

## Risks
- Entra tenant: a university tenant may block app registrations. Fallback:
  Azure for Students / free personal tenant.
- AWS new-account verification can take hours: start first.
