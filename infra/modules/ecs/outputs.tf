output "cluster_name" {
  description = "ECS Cluster 이름"

  # 참조: aws_ecs_cluster.main.name
  value = aws_ecs_cluster.main.name
}

output "cluster_arn" {
  description = "ECS Cluster ARN"

  # 참조: aws_ecs_cluster.main.arn
  value = aws_ecs_cluster.main.arn
}

output "service_name" {
  description = "ECS Service 이름"

  # 참조: aws_ecs_service.api.name
  value = aws_ecs_service.api.name
}

output "task_definition_arn" {
  description = "현재 Terraform이 관리하는 Task Definition ARN"

  # 참조: aws_ecs_task_definition.api.arn
  value = aws_ecs_task_definition.api.arn
}

output "task_definition_family" {
  description = "ECS Task Definition Family"

  # 참조: aws_ecs_task_definition.api.family
  value = aws_ecs_task_definition.api.family
}
