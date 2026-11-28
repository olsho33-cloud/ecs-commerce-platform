# ==========================================
# 1. VPC Module
# ==========================================

module "vpc" {
  # 현재 dev 디렉터리 기준 상대 경로
  # ../../modules/vpc 내부의 모든 tf 파일 사용
  source = "../../modules/vpc"

  # 참조: locals.tf의 local.name_prefix
  name_prefix = local.name_prefix

  # 참조: variables.tf의 vpc_cidr
  vpc_cidr = var.vpc_cidr

  # 참조: variables.tf의 availability_zones
  availability_zones = var.availability_zones

  # 참조: variables.tf의 enable_nat_gateway
  enable_nat_gateway = var.enable_nat_gateway
}


# ==========================================
# 2. Security Group Module
# ==========================================

module "security" {
  source = "../../modules/security"

  # 참조: locals.tf의 local.name_prefix
  name_prefix = local.name_prefix

  # 참조: module.vpc의 output "vpc_id"
  # 실제 원본: aws_vpc.main.id
  # VPC 모듈에서 생성한 VPC에 Security Group 배치
  vpc_id = module.vpc.vpc_id

  # 참조: variables.tf의 container_port
  container_port = var.container_port

  # 참조: variables.tf의 database_port
  database_port = var.database_port

  # 참조: variables.tf의 enable_https
  enable_https = var.enable_https

  # 참조: variables.tf의 allowed_ingress_cidrs
  allowed_ingress_cidrs = var.allowed_ingress_cidrs
}


# ==========================================
# 3. ECR Module
# ==========================================

module "ecr" {
  source = "../../modules/ecr"

  # 참조: locals.tf의 local.name_prefix
  name_prefix = local.name_prefix

  # 참조: variables.tf의 ecr_max_image_count
  max_image_count = var.ecr_max_image_count
}


# ==========================================
# 4. RDS Module
# ==========================================

module "rds" {
  source = "../../modules/rds"

  # 참조: locals.tf의 local.name_prefix
  name_prefix = local.name_prefix

  # 참조: module.vpc의 private_db_subnet_ids Output
  # 원본: aws_subnet.private_db[*].id
  # VPC 모듈에서 생성한 Private DB Subnet 사용
  subnet_ids = module.vpc.private_db_subnet_ids

  # 참조: module.security의 rds_security_group_id Output
  # 원본: aws_security_group.rds.id
  # ECS에서만 접근할 수 있는 RDS SG 연결
  security_group_id = module.security.rds_security_group_id

  # 참조: variables.tf의 db_name
  db_name = var.db_name

  # 참조: variables.tf의 db_username
  db_username = var.db_username

  # 참조: variables.tf의 database_port
  db_port = var.database_port

  # 참조: variables.tf의 db_instance_class
  instance_class = var.db_instance_class

  # 참조: variables.tf의 db_engine_version
  engine_version = var.db_engine_version

  # 참조: variables.tf의 db_multi_az
  multi_az = var.db_multi_az

  # 참조: variables.tf의 db_deletion_protection
  deletion_protection = var.db_deletion_protection
}


# ==========================================
# 5. CloudWatch Log Group
# ==========================================

resource "aws_cloudwatch_log_group" "ecs" {

  # 참조: locals.tf의 local.name_prefix
  name = "/ecs/${local.name_prefix}"

  # 참조: variables.tf의 log_retention_days
  retention_in_days = var.log_retention_days

  tags = {
    Name = "${local.name_prefix}-logs"
  }
}


# ==========================================
# 6. IAM Module
# ==========================================

module "iam" {
  source = "../../modules/iam"

  # 참조: locals.tf의 local.name_prefix
  name_prefix = local.name_prefix

  # 참조: module.ecr.repository_arn
  # 원본: aws_ecr_repository.api.arn
  ecr_repository_arn = module.ecr.repository_arn

  # 참조: module.rds.db_secret_arn
  # 원본: aws_db_instance.postgres.master_user_secret[0].secret_arn
  db_secret_arn = module.rds.db_secret_arn

  # 참조: 위 aws_cloudwatch_log_group.ecs.arn
  # 로그 전송 권한을 해당 Log Group으로 제한
  log_group_arn = aws_cloudwatch_log_group.ecs.arn
}


# ==========================================
# 7. ALB Module
# ==========================================

module "alb" {
  source = "../../modules/alb"

  # 참조: locals.tf의 local.name_prefix
  name_prefix = local.name_prefix

  # 참조: module.vpc.vpc_id
  # 원본: aws_vpc.main.id
  vpc_id = module.vpc.vpc_id

  # 참조: module.vpc.public_subnet_ids
  # 원본: aws_subnet.public[*].id
  public_subnet_ids = module.vpc.public_subnet_ids

  # 참조: module.security.alb_security_group_id
  # 원본: aws_security_group.alb.id
  security_group_id = module.security.alb_security_group_id

  # 참조: variables.tf의 container_port
  container_port = var.container_port

  health_check_path = "/ready"

  # 실습 종료 시 삭제할 수 있도록 비활성화
  deletion_protection = false
}


# ==========================================
# 8. ECS Module
# ==========================================

module "ecs" {
  source = "../../modules/ecs"

  # 참조: locals.tf의 local.name_prefix
  name_prefix = local.name_prefix

  # 참조: variables.tf의 aws_region
  aws_region = var.aws_region

  # 참조: variables.tf의 environment
  environment = var.environment

  # 참조: module.ecr.repository_url
  # 원본: aws_ecr_repository.api.repository_url
  # var.image_tag는 terraform.tfvars에서 v3 사용
  image_uri = "${module.ecr.repository_url}:${var.image_tag}"

  # 참조: variables.tf의 image_tag
  image_tag = var.image_tag

  # 참조: variables.tf의 container_port
  container_port = var.container_port

  # 참조: variables.tf의 task_cpu
  task_cpu = var.task_cpu

  # 참조: variables.tf의 task_memory
  task_memory = var.task_memory

  # 참조: variables.tf의 desired_count
  desired_count = var.desired_count

  # 참조: module.vpc.private_app_subnet_ids
  # 원본: aws_subnet.private_app[*].id
  private_subnet_ids = module.vpc.private_app_subnet_ids

  # 참조: module.security.ecs_security_group_id
  # 원본: aws_security_group.ecs.id
  security_group_id = module.security.ecs_security_group_id

  # 참조: module.alb.target_group_arn
  # 원본: aws_lb_target_group.api.arn
  target_group_arn = module.alb.target_group_arn

  # 참조: module.iam.execution_role_arn
  # 원본: aws_iam_role.execution.arn
  execution_role_arn = module.iam.execution_role_arn

  # 참조: module.iam.task_role_arn
  # 원본: aws_iam_role.task.arn
  task_role_arn = module.iam.task_role_arn

  # 참조: aws_cloudwatch_log_group.ecs.name
  log_group_name = aws_cloudwatch_log_group.ecs.name

  # 참조: module.rds.db_address
  # 원본: aws_db_instance.postgres.address
  db_host = module.rds.db_address

  # 참조: module.rds.db_port
  # 원본: aws_db_instance.postgres.port
  db_port = module.rds.db_port

  # 참조: module.rds.db_name
  # 원본: aws_db_instance.postgres.db_name
  db_name = module.rds.db_name

  # 참조: module.rds.db_username
  # 원본: aws_db_instance.postgres.username
  db_username = module.rds.db_username

  # 참조: module.rds.db_secret_arn
  # 실제 비밀번호가 아닌 Secret ARN
  db_secret_arn = module.rds.db_secret_arn

  # 명시적 의존성
  # IAM 정책 및 ALB Listener 생성 완료 후 ECS 생성
  # Private Subnet의 NAT Route 및 SG Rule도 먼저 준비
  depends_on = [
    module.iam,
    module.alb,
    module.vpc,
    module.security
  ]
}


# ==========================================
# 5. CloudWatch Log Group
# ==========================================

