# FinFlow Infrastructure

Terraform configuration for FinFlow's AWS infrastructure.

## Architecture

- **Compute**: ECS Fargate (API, Worker, Backoffice)
- **Data**: RDS PostgreSQL, ElastiCache Redis, S3
- **CI/CD**: GitHub Actions (see `.github/workflows/`)
- **Monitoring**: CloudWatch

## Getting started

```bash
cd environments/production
terraform init
terraform plan
```

## Environments

- `production` — single AWS account, eu-west-1
- Staging runs on a separate EC2 instance with docker-compose (not managed by Terraform)
