variable "name_prefix" {
  description = "ECR Repository 이름 접두사"
  type        = string
}

variable "max_image_count" {
  description = "보관할 최대 이미지 개수"
  type        = number
  default     = 10
}
