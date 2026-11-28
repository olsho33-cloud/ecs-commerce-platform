variable "name_prefix" {
  description = "리소스 이름 접두사"
  type        = string
}

variable "vpc_id" {
  description = "Security Group을 생성할 VPC ID"
  type        = string
}

variable "container_port" {
  description = "ECS 애플리케이션 포트"
  type        = number
  default     = 5000
}

variable "database_port" {
  description = "PostgreSQL 포트"
  type        = number
  default     = 5432
}

variable "enable_https" {
  description = "ALB HTTPS 접근 허용 여부"
  type        = bool
  default     = false
}

variable "allowed_ingress_cidrs" {
  description = "ALB 접근을 허용할 IPv4 CIDR 목록"
  type        = set(string)
  default     = ["0.0.0.0/0"]
}
