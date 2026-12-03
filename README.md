# AWS ECS Commerce Platform

AWS ECS Fargate를 이용한 주문 API 구축 및 자동 배포 프로젝트입니다. Terraform으로 AWS 인프라를 구성하고, GitHub Actions를 통해 애플리케이션 테스트부터 컨테이너 보안 검사, ECS 배포 및 검증까지 자동화했습니다.

**개인 Cloud / DevOps 포트폴리오 · AWS 서울 리전(ap-northeast-2)**

![AWS](https://img.shields.io/badge/AWS-ECS_Fargate-FF9900?logo=amazonwebservices)
![Terraform](https://img.shields.io/badge/Terraform-IaC-844FBA?logo=terraform)
![Docker](https://img.shields.io/badge/Docker-Container-2496ED?logo=docker)
![GitHub Actions](https://img.shields.io/badge/GitHub_Actions-CI%2FCD-2088FF?logo=githubactions)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-4169E1?logo=postgresql)

## 1. 프로젝트 목표

- Terraform 모듈을 활용하여 재현 가능한 AWS 인프라 구축
- 퍼블릭 ALB와 프라이빗 ECS 및 RDS를 분리하여 네트워크 접근 제어
- 장기 AWS Access Key 없이 OIDC 기반 CI/CD 구성
- 테스트 및 취약점 검사를 통과한 이미지의 자동 배포와 배포 결과 검증
- 로그, 메트릭, 알림을 이용한 장애 분석 및 이전 버전 복구 실습

## 2. Architecture

### 서비스 및 네트워크 구성

```mermaid
flowchart TB
    Client["Client"] -->|"HTTP :80"| ALB

    subgraph VPC["AWS VPC / 2 Availability Zones"]
        direction TB
        subgraph Public["Public Subnets"]
            ALB["Application Load Balancer"]
            NAT["NAT Gateway"]
        end
        subgraph App["Private Application Subnets"]
            ECS["ECS Fargate Service / Flask API"]
        end
        subgraph DB["Private Database Subnets"]
            RDS[("RDS PostgreSQL / Single-AZ")]
        end
        ALB -->|"HTTP :5000 / Target Group (IP)"| ECS
        ECS -->|"PostgreSQL TLS :5432"| RDS
        ECS -->|"Outbound HTTPS"| NAT
    end

    NAT --> ECR["Amazon ECR"]
    NAT --> SM["Secrets Manager"]
    NAT --> Logs["CloudWatch Logs"]
    ECS -.-> CW["CloudWatch Metrics and Alarms"]
    ALB -.-> CW
    RDS -.-> CW
    CW --> SNS["SNS"]
    CW --> Scaling["Application Auto Scaling"]
    Scaling -.-> ECS
```

- ALB는 두 AZ의 퍼블릭 서브넷에 배치하고, ECS Task에는 공인 IP를 할당하지 않습니다.
- RDS는 프라이빗 DB 서브넷을 사용하며 ECS Security Group에서 오는 PostgreSQL 통신만 허용합니다.
- 이미지 Pull, Secret 조회, 로그 전송에는 NAT를 통한 AWS 서비스 접근 경로를 사용합니다.
- 비용을 고려하여 NAT Gateway 1개, Single-AZ RDS, 초기 ECS Task 1개로 구성했습니다. 완전한 고가용성 운영 환경을 의미하지는 않습니다.

### CI/CD 구성

```mermaid
flowchart TD
    Push["GitHub Push / Pull Request"] --> Test["Pytest"]
    Test --> Build["Docker Build / Container Smoke Test"]
    Build --> Scan["Trivy Vulnerability Scan"]
    Scan --> Artifact["SBOM and Verified Image Artifact"]
    Artifact --> Main{"main / non-PR?"}
    Main -->|"Yes"| OIDC["GitHub OIDC / AWS STS"]
    OIDC --> ECR["Push Verified Image to ECR"]
    ECR --> Revision["Register New Task Definition"]
    Revision --> Deploy["ECS Rolling Deployment"]
    Deploy --> Verify["Verify Active Revision and API Version"]
    Main -->|"No"| Done["CI Only"]
```

CI에서 빌드한 이미지를 Artifact로 전달하여 배포 단계에서 다시 빌드하지 않습니다. 배포 작업에만 AWS OIDC 권한을 부여하며, ECS가 안정화된 이후 실제 Task Definition과 API 버전을 비교합니다.

## 3. 기술 스택 및 구현

| 영역 | 구현 내용 |
| --- | --- |
| Infrastructure | Terraform, S3 Remote State 및 Locking |
| Networking | VPC, 2 AZ, Public / Private Subnets, NAT Gateway, ALB |
| Container | Docker Multi-stage Build, Amazon ECR, ECS Fargate |
| Application | Python 3.12, Flask, Gunicorn, Pytest |
| Database | RDS PostgreSQL 16, Secrets Manager, psycopg |
| CI/CD | GitHub Actions, OIDC, Trivy, CycloneDX SBOM |
| Operations | CloudWatch Logs, Dashboard, Alarms, SNS, Auto Scaling |

### 보안 설계

- ALB → ECS → RDS 순서로 Security Group 접근 범위 제한
- ECS Execution Role, Task Role, GitHub 배포 Role 분리
- OIDC Audience 및 실제 Repository/Branch Subject 일치 조건 적용
- ECR 저장소와 ECS 서비스 단위의 배포 권한 제한 및 필요한 Role에만 `iam:PassRole` 허용
- RDS 저장 데이터 암호화, TLS 연결 설정, Secrets Manager 비밀번호 주입
- ECR Immutable Tag, Non-root 컨테이너, Linux Capability 제한
- GitHub Actions Commit SHA 고정, Trivy HIGH/CRITICAL 검사(수정 버전이 없는 취약점 제외), SBOM 생성

### 운영 및 배포 안정성

- ECS CPU/Memory, ALB 5XX/Unhealthy Target, RDS CPU/Free Storage 알람 구성
- CloudWatch Dashboard와 SNS 이메일 알림 연동
- CPU 및 메모리 기반 Target Tracking Auto Scaling
- ECS Deployment Circuit Breaker 및 Rollback 활성화
- Terraform과 CI/CD의 책임 분리: 서비스의 Task Definition Revision은 배포 파이프라인, Desired Count는 Auto Scaling이 관리

## 4. 트러블슈팅

실습에서 발생한 문제를 로그와 실제 설정을 비교하여 해결했습니다.

| 문제 | 원인 및 해결 |
| --- | --- |
| Terraform S3 Backend 인증 실패 | AWS CLI 로그인 자격 증명을 Credential Process로 연결하여 Backend 인증 해결 |
| RDS FreeTierRestrictionError | 계정의 백업 보존 기간 제한 확인 후 1일로 변경 |
| ECR 이미지 검사 실패 | OCI Image Index 호환성 문제를 단일 linux/amd64 이미지 빌드로 해결 |
| GitHub OIDC 인증 실패 | 실제 토큰의 ID 포함 Subject를 확인하고 IAM Trust Policy와 일치시킴 |
| Trivy 검사 실패 | 취약한 Debian 패키지를 보안 업데이트 후 재빌드 및 검사 |
| ECS DescribeTaskDefinition AccessDenied | 리소스 단위 제한을 지원하지 않는 조회 API의 정책 범위를 수정하고 나머지 배포 권한 제한 유지 |
| Terraform과 배포 상태 차이 | Service의 Task Definition 및 Desired Count 관리 주체를 분리 |
| RDS 삭제 보호 해제 오류 | 잘못 전달된 환경 변수의 제어 문자를 진단하고 실제 DB 식별자를 검증하여 재설정 |

## 5. API

| Method | Endpoint | 설명 |
| --- | --- | --- |
| GET | `/` | 서비스명, 버전, 환경 |
| GET | `/health` | 프로세스 상태 |
| GET | `/ready` | DB 연결 준비 상태 |
| GET | `/api/v1/orders` | 주문 목록 |
| POST | `/api/v1/orders` | 주문 생성 |
| GET | `/api/v1/info` | 배포 정보 |

## 6. 로컬 실행

Docker와 Docker Compose가 설치된 환경에서 실행할 수 있습니다. AWS 자격 증명은 로컬 테스트에 필요하지 않습니다.

```bash
git clone https://github.com/olsho33-cloud/ecs-commerce-platform.git
cd ecs-commerce-platform

docker compose -f compose.db.yaml up --build -d
curl -fsS http://localhost:5000/ready

curl -fsS -X POST http://localhost:5000/api/v1/orders \
  -H 'Content-Type: application/json' \
  -d '{"item":"keyboard","quantity":2}'

curl -fsS http://localhost:5000/api/v1/orders

docker compose -f compose.db.yaml down
```

DB 없이 메모리 모드로 실행하려면 `docker compose up --build -d`를 사용합니다. 두 Compose 환경은 같은 호스트 포트를 사용하므로 동시에 실행하지 않습니다. PostgreSQL 테스트의 named volume은 일반적인 `down`으로 삭제되지 않습니다.

## 7. 주요 코드

| 경로 | 역할 |
| --- | --- |
| [app/app.py](app/app.py) | 주문 API 및 DB 연결 |
| [app/Dockerfile](app/Dockerfile) | 컨테이너 이미지 |
| [infra/environments/dev/main.tf](infra/environments/dev/main.tf) | Terraform Root Module |
| [infra/modules/ecs/main.tf](infra/modules/ecs/main.tf) | ECS Cluster, Task Definition, Service |
| [infra/modules/rds/main.tf](infra/modules/rds/main.tf) | PostgreSQL 및 Secret 관리 |
| [infra/modules/github-oidc/main.tf](infra/modules/github-oidc/main.tf) | OIDC Trust 및 배포 권한 |
| [infra/modules/monitoring/main.tf](infra/modules/monitoring/main.tf) | 알람, SNS 및 Dashboard |
| [infra/modules/autoscaling/main.tf](infra/modules/autoscaling/main.tf) | ECS Target Tracking |
| [.github/workflows/ci-cd.yml](.github/workflows/ci-cd.yml) | CI/CD 파이프라인 |
| [scripts/ci/verify_deployment.sh](scripts/ci/verify_deployment.sh) | 배포 후 API 및 버전 검증 |

## 8. 실습 검증 및 향후 개선

실습 과정에서 로컬 API 및 DB 연동, ECS 서비스 배포, GitHub OIDC 인증, CI/CD 자동 배포, 이전 Task Definition으로의 수동 Rollback과 최신 버전 복원을 확인했습니다.

이 저장소는 개발 및 학습 환경의 구현 기록이며 상시 운영 중인 상용 서비스는 아닙니다. 실제 운영 환경에서는 다음 항목을 추가 검토해야 합니다.

- ACM 기반 HTTPS, API 인증 및 필요에 따른 WAF
- Multi-AZ RDS 및 AZ별 NAT Gateway 또는 적절한 VPC Endpoint 구성
- 애플리케이션 전용 DB 계정, 인증서 검증(`verify-full`), Secret Rotation 대응
- DB Schema Migration, 배포 및 데이터 복구 정책, 이미지 보존 정책
- 컨테이너 Root Filesystem 읽기 전용 적용과 추가 보안 검증

AWS 리소스는 실습 후 비용 관리를 위해 정리하는 것을 원칙으로 합니다. 재배포 전 AWS 계정, 리전, 비용, Terraform State 및 GitHub Variables를 확인해야 합니다.
