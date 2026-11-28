variable "name_prefix" {
  type = string
}

variable "ecs_cluster_name" {
  type = string
}

variable "ecs_service_name" {
  type = string
}

# CUSTOMIZE: 운영 환경에서는 트래픽과 비용을 고려해 변경한다.
variable "min_capacity" {
  type    = number
  default = 1
}

variable "max_capacity" {
  type    = number
  default = 3
}

variable "cpu_target" {
  type    = number
  default = 50
}

variable "memory_target" {
  type    = number
  default = 70
}

variable "scale_out_cooldown" {
  type    = number
  default = 60
}

variable "scale_in_cooldown" {
  type    = number
  default = 180
}
