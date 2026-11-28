# ==========================================
# 1. GitHub OIDC Variables
# ==========================================

variable "github_owner" {
  description = "GitHub 계정 이름"
  type        = string
}

variable "github_repository" {
  description = "GitHub Repository 이름"
  type        = string
}

variable "github_branch" {
  description = "배포를 허용할 브랜치"
  type        = string
  default     = "main"
}

variable "create_github_oidc_provider" {
  description = "GitHub OIDC Provider 신규 생성 여부"
  type        = bool
  default     = true
}


# ==========================================
# 2. GitHub OIDC Module
# ==========================================

module "github_oidc" {
  source = "../../modules/github-oidc"

  # 참조: github_subject.tf의 github_oidc_subject 변수
  # 실제 GitHub OIDC Subject를 IAM Trust Policy에 전달
  github_oidc_subject = var.github_oidc_subject

  # 참조: locals.tf의 local.name_prefix
  name_prefix = local.name_prefix

  # 참조: 위에서 선언한 GitHub 관련 변수
  github_owner      = var.github_owner
  github_repository = var.github_repository
  github_branch     = var.github_branch

  # 참조: create_github_oidc_provider 변수
  # 현재 AWS 계정에는 Provider가 없으므로 true
  create_oidc_provider = var.create_github_oidc_provider

  # 참조: module.ecr.repository_arn
  # 원본: aws_ecr_repository.api.arn
  ecr_repository_arn = module.ecr.repository_arn

  # 참조: module.ecs.cluster_arn
  # 원본: aws_ecs_cluster.main.arn
  ecs_cluster_arn = module.ecs.cluster_arn

  # 참조: module.ecs.service_name
  # 원본: aws_ecs_service.api.name
  ecs_service_name = module.ecs.service_name

  # 참조: module.ecs.task_definition_family
  # 원본: aws_ecs_task_definition.api.family
  task_definition_family = module.ecs.task_definition_family

  # 참조: module.iam.execution_role_arn
  # 원본: aws_iam_role.execution.arn
  execution_role_arn = module.iam.execution_role_arn

  # 참조: module.iam.task_role_arn
  # 원본: aws_iam_role.task.arn
  task_role_arn = module.iam.task_role_arn
}


# ==========================================
# 3. GitHub OIDC Outputs
# ==========================================

output "github_actions_role_arn" {
  # 참조: GitHub OIDC 모듈의 role_arn
  value = module.github_oidc.role_arn
}

output "github_actions_role_name" {
  # 참조: GitHub OIDC 모듈의 role_name
  value = module.github_oidc.role_name
}

output "github_oidc_provider_arn" {
  # 참조: GitHub OIDC 모듈의 oidc_provider_arn
  value = module.github_oidc.oidc_provider_arn
}

output "github_oidc_subject" {
  # 참조: GitHub OIDC 모듈의 oidc_subject
  value = module.github_oidc.oidc_subject
}
