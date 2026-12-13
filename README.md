# Study Notes: multi-cloud term project

A small study planner: sign in with Microsoft Entra ID, keep a task list,
and upload study notes. An upload triggers an event-driven function that
records the file metadata. Built to show a multi-cloud architecture, not a
big feature set.

Demo video: _TODO: add link_

## Architecture

```mermaid
flowchart LR
  U[Browser] -->|MSAL sign-in| E[Entra ID]
  U --> W[Azure Static Web Apps]
  U -->|Bearer token| F[Azure Functions API]
  F -->|validates JWT| E
  F -->|reads AWS key| K[Azure Key Vault]
  F -->|CRUD| D[(AWS DynamoDB)]
  F -->|presigned URL| S[(AWS S3, private)]
  U -->|PUT file| S
  S -->|ObjectCreated| L[AWS Lambda]
  L -->|file metadata| D
  U -.->|GA4 events| G[Google Analytics 4]
```

## Components

| Requirement | Cloud | Service | Why |
|---|---|---|---|
| Web interface | Azure | Static Web Apps (Free) | Free, global CDN |
| Backend API | Azure | Functions, Flex Consumption | Scales to zero |
| Authentication | Azure | Entra ID app registration | Required; JWT validated by the API |
| Secrets | Azure | Key Vault | AWS key never in code or plain settings |
| Database | AWS | DynamoDB on-demand | Always-free tier, no idle cost |
| Object storage | AWS | S3, private, presigned URLs | Browser uploads directly |
| Event function | AWS | Lambda on S3 ObjectCreated | Non-HTTP trigger |
| Analytics | Google | GA4 | Events: `login`, `add_task`, `upload_note` |

The two clouds talk in both directions: the Azure API calls S3 and DynamoDB,
and the AWS Lambda writes the metadata the Azure API later reads.

## Repository layout

- `app/frontend`: static site (MSAL.js, GA4)
- `app/api`: Azure Functions (Node 20)
- `infra/aws`, `infra/azure`: one Terraform stack per cloud
- `infra/bootstrap.sh`: creates the remote state backends
- `.github/workflows`: CI (PR) and deploy (main)

## Deploy

1. Create the cloud accounts and a budget alert on each (see below).
2. `source env.sh`, then `az login` and `aws configure`.
3. `infra/bootstrap.sh` creates the state backends.
4. `terraform apply` in `infra/aws`, then in `infra/azure`
   (the first apply is local because it creates the CI identities).
5. Set the repository variables: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`,
   `AZURE_SUBSCRIPTION_ID`, `AWS_PLAN_ROLE_ARN`, `AWS_DEPLOY_ROLE_ARN`.
6. Open a pull request: CI runs checks and `terraform plan` on both stacks.
   Merging to `main` applies both stacks and deploys the API and the site.

Cloud access from GitHub Actions uses OIDC; no keys are stored in GitHub.
The Static Web Apps deploy token is fetched at run time.

## Created by hand (and why)

| Item | Why |
|---|---|
| Azure and AWS accounts, budget alerts ($5) | Account-level, before any Terraform |
| State storage account and S3 bucket + lock table (`infra/bootstrap.sh`) | Terraform cannot create its own backend |
| First local `terraform apply` of both stacks | Creates the OIDC identities the pipeline needs |
| AWS IAM user for the CLI (bootstrap only) | Credentials for the first apply |
| GA4 property and measurement ID | No stable Terraform support |

## Cost

_TODO: estimate and a screenshot of the actual cost from both clouds._
Expected: under USD 2, all services are free tier or scale to zero.
The environment is removed with `terraform destroy` after recording.

## Security notes

- No secrets in the repo; `*.tfvars` and state are git-ignored.
- The GitHub deploy role is broad (AdministratorAccess) to keep the project
  small; a real project would scope it down.
- The AWS access key used by the API lives in Key Vault and in Terraform
  state (private, encrypted bucket).

## What I would improve

- Replace the stored AWS key with workload identity federation
  (Entra token exchanged for an AWS role).
- Scope the pipeline roles down and require reviews on `main`.

## Contributions

_TODO: member contributions._


## Youtube Demo 
https://youtu.be/N1fWRyLWruU
