output "project_name_prefix" {
  description = "AWS 리소스 공통 이름"

  # 참조: locals.tf의 local.name_prefix
  value = local.name_prefix
}

output "aws_account_id" {
  description = "현재 인증된 AWS 계정 ID"

  # 참조: data.tf의 data.aws_caller_identity.current
  # 해당 데이터 소스의 account_id 속성
  value = data.aws_caller_identity.current.account_id
}


# ==========================================
# Network Outputs
# ==========================================

output "vpc_id" {
  # 참조: VPC 모듈의 output "vpc_id"
  value = module.vpc.vpc_id
}

output "public_subnet_ids" {
  # 참조: VPC 모듈의 output "public_subnet_ids"
  value = module.vpc.public_subnet_ids
}

output "private_app_subnet_ids" {
  # 참조: VPC 모듈의 output "private_app_subnet_ids"
  value = module.vpc.private_app_subnet_ids
}

output "private_db_subnet_ids" {
  # 참조: VPC 모듈의 output "private_db_subnet_ids"
  value = module.vpc.private_db_subnet_ids
}

output "nat_gateway_id" {
  # 참조: VPC 모듈의 output "nat_gateway_id"
  value = module.vpc.nat_gateway_id
}


# ==========================================
# Security Outputs
# ==========================================

output "alb_security_group_id" {
  # 참조: Security 모듈의 ALB Security Group Output
  value = module.security.alb_security_group_id
}

output "ecs_security_group_id" {
  # 참조: Security 모듈의 ECS Security Group Output
  value = module.security.ecs_security_group_id
}

output "rds_security_group_id" {
  # 참조: Security 모듈의 RDS Security Group Output
  value = module.security.rds_security_group_id
}


# ==========================================
# ECR Outputs
# ==========================================

output "ecr_repository_name" {
  # 참조: ECR 모듈의 repository_name Output
  value = module.ecr.repository_name
}

output "ecr_repository_url" {
  # 참조: ECR 모듈의 repository_url Output
  value = module.ecr.repository_url
}

output "ecr_repository_arn" {
  # 참조: ECR 모듈의 repository_arn Output
  value = module.ecr.repository_arn
}


# ==========================================
# RDS Outputs
# ==========================================

output "rds_identifier" {
  # 참조: RDS 모듈의 db_identifier Output
  value = module.rds.db_identifier
}

output "rds_address" {
  # 참조: RDS 모듈의 db_address Output
  value = module.rds.db_address
}

output "rds_endpoint" {
  # 참조: RDS 모듈의 db_endpoint Output
  value = module.rds.db_endpoint
}

output "rds_secret_arn" {
  # 참조: RDS 모듈의 db_secret_arn Output
  # 실제 비밀번호는 출력하지 않음
  value = module.rds.db_secret_arn
}


# ==========================================
# Application Outputs
# ==========================================

output "application_url" {
  description = "외부에서 접근할 API URL"

  # 참조: module.alb.alb_dns_name
  # 원본: aws_lb.main.dns_name
  value = "http://${module.alb.alb_dns_name}"
}

output "alb_dns_name" {
  # 참조: ALB 모듈의 alb_dns_name
  value = module.alb.alb_dns_name
}

output "alb_arn" {
  # 참조: ALB 모듈의 alb_arn
  value = module.alb.alb_arn
}

output "target_group_arn" {
  # 참조: ALB 모듈의 target_group_arn
  value = module.alb.target_group_arn
}

output "ecs_cluster_name" {
  # 참조: ECS 모듈의 cluster_name
  value = module.ecs.cluster_name
}

output "ecs_cluster_arn" {
  # 참조: ECS 모듈의 cluster_arn
  value = module.ecs.cluster_arn
}

output "ecs_service_name" {
  # 참조: ECS 모듈의 service_name
  value = module.ecs.service_name
}

output "ecs_task_definition_arn" {
  # 참조: ECS 모듈의 task_definition_arn
  value = module.ecs.task_definition_arn
}

output "ecs_task_definition_family" {
  # 참조: ECS 모듈의 task_definition_family
  value = module.ecs.task_definition_family
}

output "ecs_execution_role_arn" {
  # 참조: IAM 모듈의 execution_role_arn
  value = module.iam.execution_role_arn
}

output "ecs_task_role_arn" {
  # 참조: IAM 모듈의 task_role_arn
  value = module.iam.task_role_arn
}

output "cloudwatch_log_group_name" {
  # 참조: aws_cloudwatch_log_group.ecs.name
  value = aws_cloudwatch_log_group.ecs.name
}
