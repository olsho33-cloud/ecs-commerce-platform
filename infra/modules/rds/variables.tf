variable "name_prefix" {
  description = "RDS 리소스 이름 접두사"
  type        = string
}

variable "subnet_ids" {
  description = "RDS 전용 Private Subnet ID 목록"
  type        = list(string)
}

variable "security_group_id" {
  description = "RDS에 연결할 Security Group ID"
  type        = string
}

variable "db_name" {
  description = "초기 데이터베이스 이름"
  type        = string
  default     = "commerce"
}

variable "db_username" {
  description = "RDS Master 사용자 이름"
  type        = string
  default     = "commerceadmin"
}

variable "db_port" {
  description = "PostgreSQL 연결 포트"
  type        = number
  default     = 5432
}

variable "instance_class" {
  description = "RDS 인스턴스 타입"
  type        = string
  default     = "db.t4g.micro"
}

variable "engine_version" {
  description = "PostgreSQL 메이저 버전"
  type        = string
  default     = "16"
}

variable "multi_az" {
  description = "Multi-AZ 활성화 여부"
  type        = bool
  default     = false
}

variable "deletion_protection" {
  description = "RDS 삭제 보호 여부"
  type        = bool
  default     = true
}
