variable "name_prefix" {
  description = "IAM 리소스 이름 접두사"
  type        = string
}

# CUSTOMIZE: 다른 프로젝트에서는 GitHub 계정 변경
variable "github_owner" {
  description = "GitHub Repository 소유자"
  type        = string
}

# CUSTOMIZE: 다른 프로젝트에서는 Repository 이름 변경
variable "github_repository" {
  description = "GitHub Repository 이름"
  type        = string
}

variable "github_branch" {
  description = "AWS 배포를 허용할 GitHub 브랜치"
  type        = string
  default     = "main"
}

variable "create_oidc_provider" {
  description = "GitHub OIDC Provider 신규 생성 여부"
  type        = bool
  default     = true
}

variable "ecr_repository_arn" {
  description = "이미지 Push를 허용할 ECR Repository ARN"
  type        = string
}

variable "ecs_cluster_arn" {
  description = "배포 대상 ECS Cluster ARN"
  type        = string
}

variable "ecs_service_name" {
  description = "배포 대상 ECS Service 이름"
  type        = string
}

variable "task_definition_family" {
  description = "ECS Task Definition Family"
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
