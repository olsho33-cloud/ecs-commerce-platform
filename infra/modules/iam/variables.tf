variable "name_prefix" {
  description = "IAM 리소스 이름 접두사"
  type        = string
}

variable "ecr_repository_arn" {
  description = "이미지 Pull을 허용할 ECR Repository ARN"
  type        = string
}

variable "db_secret_arn" {
  description = "조회할 RDS Secrets Manager Secret ARN"
  type        = string
}

variable "log_group_arn" {
  description = "로그 전송을 허용할 CloudWatch Log Group ARN"
  type        = string
}
