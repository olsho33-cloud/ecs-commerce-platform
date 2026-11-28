module "autoscaling" {
  source = "../../modules/autoscaling"

  # locals.tf의 프로젝트 접두사
  name_prefix = local.name_prefix

  # ECS 모듈 outputs.tf의 Cluster 및 Service 이름
  ecs_cluster_name = module.ecs.cluster_name
  ecs_service_name = module.ecs.service_name

  # CUSTOMIZE: 비용 및 서비스 트래픽에 따라 조정
  min_capacity = 1
  max_capacity = 3

  cpu_target    = 50
  memory_target = 70

  scale_out_cooldown = 60
  scale_in_cooldown  = 180

  # ECS Service가 생성된 이후 Scaling 대상을 등록한다.
  depends_on = [module.ecs]
}

output "autoscaling_resource_id" {
  value = module.autoscaling.scaling_resource_id
}
