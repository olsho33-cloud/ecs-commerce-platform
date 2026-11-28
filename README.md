# AWS ECS Commerce Platform

![AWS](https://img.shields.io/badge/AWS-Cloud-FF9900)
![Terraform](https://img.shields.io/badge/Terraform-IaC-844FBA)
![Docker](https://img.shields.io/badge/Docker-Container-2496ED)
![Python](https://img.shields.io/badge/Python-Flask-3776AB)
![GitHub Actions](https://img.shields.io/badge/GitHub_Actions-CI%2FCD-2088FF)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-Database-4169E1)

## 프로젝트 소개

AWS ECS Fargate 기반의 컨테이너 애플리케이션 운영 환경을
Terraform으로 구축한 개인 Cloud/DevOps 실습 프로젝트입니다.

단순 애플리케이션 배포를 넘어 인프라 자동화, 네트워크 분리,
IAM 최소 권한, CI/CD, 컨테이너 보안 검사, 모니터링,
Auto Scaling 및 Rollback을 구현하고 검증하는 것을 목표로 합니다.

## Architecture

```mermaid
flowchart LR
    Dev[Developer] --> GitHub[GitHub]
    GitHub --> CI[GitHub Actions]
    CI --> Test[Pytest / Trivy]
    Test --> ECR[Amazon ECR]
    CI -->|OIDC| IAM[IAM Role]
    IAM --> ECS[ECS Fargate]

    User[Client] --> ALB[ALB]
    ALB --> ECS
    ECR --> ECS
    ECS --> RDS[(PostgreSQL)]
    Secrets[Secrets Manager] --> ECS

    ECS --> CW[CloudWatch]
    ALB --> CW
    RDS --> CW
    CW --> SNS[SNS]
    CW --> AS[Auto Scaling]
    AS --> ECS
```

[상세 아키텍처 및 설계 근거](docs/architecture/architecture.md)

## 기술 스택

| 영역 | 기술 |
|---|---|
| Cloud | AWS |
| Infrastructure as Code | Terraform |
| Container | Docker, ECS Fargate |
| Container Registry | Amazon ECR |
| Networking | VPC, Subnet, NAT Gateway, ALB |
| Database | Amazon RDS PostgreSQL |
| Authentication | IAM, GitHub OIDC |
| Secret Management | AWS Secrets Manager |
| CI/CD | GitHub Actions |
| Security | Trivy, CycloneDX SBOM |
| Monitoring | CloudWatch, SNS |
| Scaling | Application Auto Scaling |
| Application | Python, Flask, Gunicorn |
| Testing | Pytest, hey |

## 주요 구현 기능

### Infrastructure

- Terraform 기반 모듈형 인프라 구성
- S3 Remote State 및 State Locking
- Public / Private Application / Private Database Subnet 분리
- ALB 기반 ECS Fargate 서비스 연결
- RDS PostgreSQL 데이터 영속성

### Security

- Security Group 기반 계층별 접근 제어
- ECS Task Public IP 비활성화
- GitHub Actions OIDC 기반 임시 AWS 자격 증명
- ECS Execution Role과 Task Role 분리
- Secrets Manager 기반 데이터베이스 비밀번호 관리
- RDS 저장 데이터 암호화 및 SSL 연결 강제
- ECR Immutable Tag
- Non-root Container
- Trivy 취약점 검사 및 SBOM 생성

### CI/CD

1. GitHub Push
2. Python Unit Test
3. Docker Image Build
4. Container Smoke Test
5. Trivy Security Scan
6. SBOM Generation
7. OIDC Authentication
8. ECR Image Push
9. ECS Task Definition Registration
10. ECS Rolling Deployment
11. Application Health Verification

### Operations

- CloudWatch Dashboard
- ECS, ALB, RDS Metric Alarm
- SNS 이메일 알림
- CPU 및 Memory Target Tracking Auto Scaling
- CloudWatch Logs Insights
- ECS Task Definition 기반 수동 Rollback

## API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| GET | / | 서비스 기본 정보 |
| GET | /health | 애플리케이션 상태 확인 |
| GET | /ready | 데이터베이스 연결 상태 확인 |
| GET | /api/v1/orders | 주문 목록 조회 |
| POST | /api/v1/orders | 주문 생성 |
| GET | /api/v1/info | 배포 정보 조회 |

## Local Development

```bash
docker compose up --build -d

curl http://localhost:5000/health

docker compose down
```

PostgreSQL 연동 테스트:

```bash
docker compose -f compose.db.yaml up --build -d

curl http://localhost:5000/ready

docker compose -f compose.db.yaml down
```

## Troubleshooting

프로젝트 진행 중 발생한 오류와 원인 분석,
해결 과정 및 학습 내용을 별도 문서로 정리했습니다.

[트러블슈팅 문서](docs/troubleshooting/troubleshooting.md)

## Implementation Evidence

[실습 결과 및 검증 자료](docs/evidence/)

## Design Trade-offs and Limitations

본 프로젝트는 비용을 고려한 개발 및 학습 환경입니다.

- Single NAT Gateway 및 Single-AZ RDS 구성
- 실습용 HTTP 엔드포인트
- API 사용자 인증 미구현
- 애플리케이션 전용 DB 계정 분리 필요
- 운영 환경에서는 HTTPS, WAF, Multi-AZ 및
  고객 관리형 KMS 키 적용을 추가 검토해야 합니다.
- 취약점 검사는 배포 시점의 보안 상태를 검증하며,
  모든 보안 위험이 제거되었음을 보장하지 않습니다.

## Deployment Status

AWS 리소스는 실습 검증 이후 비용 관리를 위해 삭제할 예정입니다.
소스 코드와 검증 자료는 GitHub에 보존합니다.
