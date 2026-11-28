variable "name_prefix" {
  description = "ECS 리소스 이름 접두사"
  type        = string
}

variable "aws_region" {
  description = "AWS 리전"
  type        = string
}

variable "environment" {
  description = "애플리케이션 환경"
  type        = string
}

variable "image_uri" {
  description = "ECR Repository URL 및 이미지 태그"
  type        = string
}

variable "image_tag" {
  description = "배포 이미지 버전"
  type        = string
}

variable "container_port" {
  description = "컨테이너 포트"
  type        = number
  default     = 5000
}

variable "task_cpu" {
  description = "Fargate Task CPU"
  type        = number
  default     = 256
}

variable "task_memory" {
  description = "Fargate Task Memory MiB"
  type        = number
  default     = 512
}

variable "desired_count" {
  description = "유지할 ECS Task 개수"
  type        = number
  default     = 1
}

variable "private_subnet_ids" {
  description = "ECS Task가 배치될 Private Subnet"
  type        = list(string)
}

variable "security_group_id" {
  description = "ECS Task Security Group ID"
  type        = string
}

variable "target_group_arn" {
  description = "ALB Target Group ARN"
  type        = string
}

variable "execution_role_arn" {
  description = "ECS Execution Role ARN"
  type        = string
}

variable "task_role_arn" {
  description = "ECS Task Role ARN"
  type        = string
}

variable "log_group_name" {
  description = "CloudWatch Log Group 이름"
  type        = string
}

variable "db_host" {
  description = "RDS PostgreSQL DNS 주소"
  type        = string
}

variable "db_port" {
  description = "PostgreSQL 포트"
  type        = number
  default     = 5432
}

variable "db_name" {
  description = "PostgreSQL 데이터베이스 이름"
  type        = string
}

variable "db_username" {
  description = "PostgreSQL 사용자 이름"
  type        = string
}

variable "db_secret_arn" {
  description = "RDS Secrets Manager Secret ARN"
  type        = string
}
