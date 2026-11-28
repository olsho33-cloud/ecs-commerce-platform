# ============================================================
# ECS Service Auto Scaling 대상 등록
# ============================================================

resource "aws_appautoscaling_target" "ecs" {
  service_namespace  = "ecs"
  scalable_dimension = "ecs:service:DesiredCount"

  # Root Module에서 전달받은 ECS Cluster와 Service 이름을
  # 조합하여 Scaling 대상 리소스를 지정한다.
  resource_id = "service/${var.ecs_cluster_name}/${var.ecs_service_name}"

  min_capacity = var.min_capacity
  max_capacity = var.max_capacity
}

# ============================================================
# CPU Target Tracking Policy
# ============================================================

resource "aws_appautoscaling_policy" "cpu" {
  name        = "${var.name_prefix}-cpu-scaling"
  policy_type = "TargetTrackingScaling"

  # 위 aws_appautoscaling_target.ecs 리소스의 속성을 참조한다.
  resource_id        = aws_appautoscaling_target.ecs.resource_id
  scalable_dimension = aws_appautoscaling_target.ecs.scalable_dimension
  service_namespace  = aws_appautoscaling_target.ecs.service_namespace

  target_tracking_scaling_policy_configuration {
    target_value = var.cpu_target

    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }

    scale_out_cooldown = var.scale_out_cooldown
    scale_in_cooldown  = var.scale_in_cooldown
  }
}

# ============================================================
# Memory Target Tracking Policy
# ============================================================

resource "aws_appautoscaling_policy" "memory" {
  name        = "${var.name_prefix}-memory-scaling"
  policy_type = "TargetTrackingScaling"

  # 동일한 ECS Service를 Scaling 대상으로 사용한다.
  resource_id        = aws_appautoscaling_target.ecs.resource_id
  scalable_dimension = aws_appautoscaling_target.ecs.scalable_dimension
  service_namespace  = aws_appautoscaling_target.ecs.service_namespace

  target_tracking_scaling_policy_configuration {
    target_value = var.memory_target

    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageMemoryUtilization"
    }

    scale_out_cooldown = var.scale_out_cooldown
    scale_in_cooldown  = var.scale_in_cooldown
  }
}
