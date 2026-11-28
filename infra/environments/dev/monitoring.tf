variable "notification_email" {
  description = "CloudWatch 장애 알림 수신 이메일"
  type        = string
  default     = null
  nullable    = true
}

module "monitoring" {
  source = "../../modules/monitoring"

  # locals.tf에서 정의한 프로젝트 이름 접두사
  name_prefix = local.name_prefix

  # variables.tf의 AWS 리전 변수
  aws_region = var.aws_region

  # ECS 모듈 outputs.tf의 Cluster 및 Service 이름
  ecs_cluster_name = module.ecs.cluster_name
  ecs_service_name = module.ecs.service_name

  # ALB 모듈의 alb_arn 출력에서 ARN suffix를 추출한다.
  # CloudWatch Dimension은 전체 ARN이 아닌 suffix를 사용한다.
  alb_arn_suffix = split("loadbalancer/", module.alb.alb_arn)[1]

  # ALB 모듈의 target_group_arn 출력에서 suffix를 추출한다.
  target_group_arn_suffix = "targetgroup/${split("targetgroup/", module.alb.target_group_arn)[1]}"

  # RDS 모듈 outputs.tf의 DB Instance 식별자
  rds_identifier = module.rds.db_identifier

  notification_email = var.notification_email

  cpu_threshold          = 80
  memory_threshold       = 80
  rds_cpu_threshold      = 80
  rds_free_storage_bytes = 2147483648
}

output "cloudwatch_dashboard_name" {
  value = module.monitoring.dashboard_name
}

output "cloudwatch_alarm_names" {
  value = module.monitoring.alarm_names
}

output "sns_topic_arn" {
  value = module.monitoring.sns_topic_arn
}
