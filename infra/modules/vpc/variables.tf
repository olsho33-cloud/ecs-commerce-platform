variable "name_prefix" {
  description = "리소스 이름 공통 접두사"
  type        = string
}

variable "vpc_cidr" {
  description = "VPC IPv4 CIDR"
  type        = string
}

variable "availability_zones" {
  description = "리소스를 배치할 가용 영역"
  type        = list(string)
}

variable "enable_nat_gateway" {
  description = "NAT Gateway 생성 여부"
  type        = bool
  default     = true
}
