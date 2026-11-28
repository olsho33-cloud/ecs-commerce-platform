# ECS Commerce Platform

AWS ECS Fargate 기반의 컨테이너 애플리케이션
배포 및 운영 자동화 프로젝트입니다.

## Architecture

Internet
  -> Application Load Balancer
  -> ECS Fargate
  -> Amazon RDS PostgreSQL

Supporting Services:

- Amazon ECR
- AWS Secrets Manager
- Amazon CloudWatch
- AWS IAM
- Amazon S3 Terraform Backend
- GitHub Actions

## Technology Stack

| Category | Technology |
|---|---|
| Cloud | AWS |
| Infrastructure as Code | Terraform |
| Container | Docker |
| Container Orchestration | ECS Fargate |
| Application | Python, Flask, Gunicorn |
| Database | PostgreSQL |
| CI/CD | GitHub Actions |
| Authentication | GitHub OIDC |
| Monitoring | CloudWatch |

## Project Structure

- app/: Flask application and Docker configuration
- infra/bootstrap/: Terraform remote backend
- infra/environments/: Environment configuration
- infra/modules/: Reusable Terraform modules
- .github/workflows/: CI/CD pipelines

## API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| GET | / | Application information |
| GET | /health | Liveness check |
| GET | /ready | Readiness and database check |
| GET | /api/v1/orders | List orders |
| POST | /api/v1/orders | Create order |

## Security

- Private ECS and RDS subnets
- Least-privilege IAM policies
- Secrets Manager database credentials
- Encrypted RDS storage
- Immutable ECR image tags
- Non-root container execution
- Terraform remote state protection

## Project Status

Under development.

CI/CD, monitoring, deployment validation and operational
documentation will be completed in subsequent phases.

This project is a learning environment and is not intended
to process real customer data.
