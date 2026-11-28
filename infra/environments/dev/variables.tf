# ==========================================
# AWS 기본 설정
# ==========================================

variable "aws_region" {
  description = "AWS 리소스를 생성할 리전"
  type        = string
  default     = "ap-northeast-2"
}

variable "aws_profile" {
  description = "로컬 AWS CLI 인증 프로파일"
  type        = string
  default     = null
  nullable    = true
}

variable "project_name" {
  description = "AWS 리소스 이름에 사용할 프로젝트명"
  type        = string
  default     = "ecs-commerce"
}

variable "environment" {
  description = "배포 환경"
  type        = string
  default     = "dev"

  validation {
    condition = contains(
      ["dev", "staging", "prod"],
      var.environment
    )

    error_message = "환경은 dev, staging, prod 중 하나여야 합니다."
  }
}


# ==========================================
# 네트워크 설정
# ==========================================

variable "vpc_cidr" {
  description = "VPC 전체 IPv4 CIDR"
  type        = string
  default     = "10.20.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "유효한 IPv4 CIDR을 입력해야 합니다."
  }
}

variable "availability_zones" {
  description = "리소스를 배치할 가용 영역"
  type        = list(string)

  default = [
    "ap-northeast-2a",
    "ap-northeast-2c"
  ]

  validation {
    condition = (
      length(var.availability_zones) == 2 &&
      length(distinct(var.availability_zones)) == 2
    )

    error_message = "서로 다른 가용 영역 2개를 지정해야 합니다."
  }
}


# ==========================================
# ECS 애플리케이션 설정
# ==========================================

variable "container_port" {
  description = "애플리케이션 컨테이너 포트"
  type        = number
  default     = 5000
}

variable "task_cpu" {
  description = "Fargate Task CPU 단위"
  type        = number
  default     = 256
}

variable "task_memory" {
  description = "Fargate Task 메모리 MiB"
  type        = number
  default     = 512
}

variable "desired_count" {
  description = "유지할 ECS Task 개수"
  type        = number
  default     = 1
}

variable "image_tag" {
  description = "ECR에서 배포할 이미지 태그"
  type        = string
  default     = "v1"
}

variable "log_retention_days" {
  description = "CloudWatch Logs 보존 기간"
  type        = number
  default     = 7
}


# ==========================================
# 추가 네트워크 및 보안 설정
# ==========================================

variable "enable_nat_gateway" {
  description = "NAT Gateway 생성 여부"
  type        = bool
  default     = true
}

variable "database_port" {
  description = "PostgreSQL 연결 포트"
  type        = number
  default     = 5432
}

variable "enable_https" {
  description = "ALB HTTPS 활성화 여부"
  type        = bool
  default     = false
}

variable "allowed_ingress_cidrs" {
  description = "ALB 접근 허용 IPv4 CIDR"
  type        = set(string)
  default     = ["0.0.0.0/0"]
}


# ==========================================
# RDS Configuration
# ==========================================

variable "db_name" {
  description = "PostgreSQL 데이터베이스 이름"
  type        = string
  default     = "commerce"
}

variable "db_username" {
  description = "PostgreSQL Master 사용자"
  type        = string
  default     = "commerceadmin"
}

variable "db_instance_class" {
  description = "RDS 인스턴스 사양"
  type        = string
  default     = "db.t4g.micro"
}

variable "db_engine_version" {
  description = "PostgreSQL 메이저 버전"
  type        = string
  default     = "16"
}

variable "db_multi_az" {
  description = "RDS Multi-AZ 활성화"
  type        = bool
  default     = false
}

variable "db_deletion_protection" {
  description = "RDS 삭제 보호"
  type        = bool
  default     = true
}

variable "ecr_max_image_count" {
  description = "ECR 최대 보관 이미지 개수"
  type        = number
  default     = 10
}
