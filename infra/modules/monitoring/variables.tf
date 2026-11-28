variable "name_prefix" {
  description = "리소스 이름에 사용할 프로젝트 접두사"
  type        = string
}

variable "aws_region" {
  description = "CloudWatch 지표가 존재하는 AWS 리전"
  type        = string
}

variable "ecs_cluster_name" {
  description = "모니터링 대상 ECS Cluster 이름"
  type        = string
}

variable "ecs_service_name" {
  description = "모니터링 대상 ECS Service 이름"
  type        = string
}

variable "alb_arn_suffix" {
  description = "CloudWatch ALB Dimension에 사용할 ARN suffix"
  type        = string
}

variable "target_group_arn_suffix" {
  description = "CloudWatch TargetGroup Dimension에 사용할 ARN suffix"
  type        = string
}

variable "rds_identifier" {
  description = "모니터링 대상 RDS 인스턴스 식별자"
  type        = string
}

variable "notification_email" {
  description = "SNS 장애 알림을 수신할 이메일"
  type        = string
  default     = null
  nullable    = true
}

# CUSTOMIZE: 서비스 특성에 따라 임계값을 조정한다.
variable "cpu_threshold" {
  type    = number
  default = 80
}

variable "memory_threshold" {
  type    = number
  default = 80
}

variable "rds_cpu_threshold" {
  type    = number
  default = 80
}

variable "rds_free_storage_bytes" {
  description = "RDS 여유 저장 공간 경고 기준: 기본 2GiB"
  type        = number
  default     = 2147483648
}
