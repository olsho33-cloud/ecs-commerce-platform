variable "name_prefix" {
  description = "ALB 리소스 이름 접두사"
  type        = string
}

variable "vpc_id" {
  description = "ALB Target Group이 속할 VPC ID"
  type        = string
}

variable "public_subnet_ids" {
  description = "ALB가 배치될 Public Subnet ID 목록"
  type        = list(string)
}

variable "security_group_id" {
  description = "ALB Security Group ID"
  type        = string
}

variable "container_port" {
  description = "ECS 컨테이너 포트"
  type        = number
  default     = 5000
}

variable "health_check_path" {
  description = "ALB Health Check 경로"
  type        = string
  default     = "/ready"
}

variable "deletion_protection" {
  description = "ALB 삭제 보호"
  type        = bool
  default     = false
}
