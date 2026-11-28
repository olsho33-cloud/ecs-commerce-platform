# ============================================================
# SNS: CloudWatch 장애 알림 전달
# ============================================================

resource "aws_sns_topic" "alerts" {
  name = "${var.name_prefix}-alerts"

}

resource "aws_sns_topic_subscription" "email" {
  # 이메일이 입력된 경우에만 구독을 생성한다.
  count = var.notification_email == null ? 0 : 1

  # 위 aws_sns_topic.alerts 리소스의 ARN을 참조한다.
  topic_arn = aws_sns_topic.alerts.arn

  protocol = "email"
  endpoint = var.notification_email
}

data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

# CloudWatch가 해당 SNS Topic에 알림을 전송하도록 허용한다.
data "aws_iam_policy_document" "sns" {
  statement {
    sid    = "AllowCloudWatchPublish"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["cloudwatch.amazonaws.com"]
    }

    actions = ["sns:Publish"]

    # 위에서 생성한 SNS Topic에만 Publish를 허용한다.
    resources = [aws_sns_topic.alerts.arn]

    # 현재 AWS 계정에서 발생한 알림으로 제한한다.
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"

      # 현재 인증된 AWS 계정 ID를 참조한다.
      values = [data.aws_caller_identity.current.account_id]
    }

    # 현재 프로젝트의 CloudWatch Alarm으로 제한한다.
    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"

      values = [
        "arn:${data.aws_partition.current.partition}:cloudwatch:${var.aws_region}:${data.aws_caller_identity.current.account_id}:alarm:${var.name_prefix}-*"
      ]
    }
  }
}

resource "aws_sns_topic_policy" "alerts" {
  # aws_sns_topic.alerts의 ARN을 참조한다.
  arn = aws_sns_topic.alerts.arn

  # 위에서 생성한 IAM 정책 문서의 JSON을 참조한다.
  policy = data.aws_iam_policy_document.sns.json
}

# ============================================================
# CloudWatch Alarm 공통 설정
# ============================================================

locals {
  ecs_dimensions = {
    ClusterName = var.ecs_cluster_name
    ServiceName = var.ecs_service_name
  }

  alb_dimensions = {
    LoadBalancer = var.alb_arn_suffix
    TargetGroup  = var.target_group_arn_suffix
  }

  rds_dimensions = {
    DBInstanceIdentifier = var.rds_identifier
  }

  alarms = {
    ecs-cpu-high = {
      namespace   = "AWS/ECS"
      metric_name = "CPUUtilization"
      statistic   = "Average"
      threshold   = var.cpu_threshold
      comparison  = "GreaterThanOrEqualToThreshold"
      dimensions  = local.ecs_dimensions
      periods     = 2
    }

    ecs-memory-high = {
      namespace   = "AWS/ECS"
      metric_name = "MemoryUtilization"
      statistic   = "Average"
      threshold   = var.memory_threshold
      comparison  = "GreaterThanOrEqualToThreshold"
      dimensions  = local.ecs_dimensions
      periods     = 2
    }

    alb-target-5xx = {
      namespace   = "AWS/ApplicationELB"
      metric_name = "HTTPCode_Target_5XX_Count"
      statistic   = "Sum"
      threshold   = 5
      comparison  = "GreaterThanOrEqualToThreshold"
      dimensions  = local.alb_dimensions
      periods     = 1
    }

    alb-unhealthy-host = {
      namespace   = "AWS/ApplicationELB"
      metric_name = "UnHealthyHostCount"
      statistic   = "Maximum"
      threshold   = 1
      comparison  = "GreaterThanOrEqualToThreshold"
      dimensions  = local.alb_dimensions
      periods     = 2
    }

    rds-cpu-high = {
      namespace   = "AWS/RDS"
      metric_name = "CPUUtilization"
      statistic   = "Average"
      threshold   = var.rds_cpu_threshold
      comparison  = "GreaterThanOrEqualToThreshold"
      dimensions  = local.rds_dimensions
      periods     = 2
    }

    rds-storage-low = {
      namespace   = "AWS/RDS"
      metric_name = "FreeStorageSpace"
      statistic   = "Minimum"
      threshold   = var.rds_free_storage_bytes
      comparison  = "LessThanOrEqualToThreshold"
      dimensions  = local.rds_dimensions
      periods     = 2
    }
  }
}

# for_each를 사용하여 위에서 정의한 Alarm 6개를 생성한다.
resource "aws_cloudwatch_metric_alarm" "main" {
  for_each = local.alarms

  alarm_name        = "${var.name_prefix}-${each.key}"
  alarm_description = "Monitoring alarm: ${each.key}"

  namespace           = each.value.namespace
  metric_name         = each.value.metric_name
  statistic           = each.value.statistic
  threshold           = each.value.threshold
  comparison_operator = each.value.comparison
  dimensions          = each.value.dimensions

  period              = 60
  evaluation_periods  = each.value.periods
  datapoints_to_alarm = each.value.periods

  # 5XX 지표는 오류가 없으면 발행되지 않을 수 있다.
  # 나머지 지표의 데이터 누락은 정상 상태로 간주하지 않는다.
  treat_missing_data = each.key == "alb-target-5xx" ? "notBreaching" : "missing"

  # SNS Topic ARN을 참조하여 장애 및 복구 알림을 전달한다.
  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]

  # SNS 접근 정책이 먼저 생성되도록 의존성을 지정한다.
  depends_on = [aws_sns_topic_policy.alerts]
}

# ============================================================
# CloudWatch Dashboard
# ============================================================

locals {
  dashboard_metrics = [
    {
      title = "ECS CPU and Memory"
      metrics = [
        ["AWS/ECS", "CPUUtilization", "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_service_name],
        ["AWS/ECS", "MemoryUtilization", "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_service_name]
      ]
      stat = "Average"
    },
    {
      title = "ALB Request Count"
      metrics = [
        ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", var.alb_arn_suffix]
      ]
      stat = "Sum"
    },
    {
      title = "ALB Target Response Time"
      metrics = [
        ["AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", var.alb_arn_suffix, "TargetGroup", var.target_group_arn_suffix]
      ]
      stat = "Average"
    },
    {
      title = "ALB Target Errors"
      metrics = [
        ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", var.alb_arn_suffix, "TargetGroup", var.target_group_arn_suffix]
      ]
      stat = "Sum"
    },
    {
      title = "Healthy and Unhealthy Targets"
      metrics = [
        ["AWS/ApplicationELB", "HealthyHostCount", "LoadBalancer", var.alb_arn_suffix, "TargetGroup", var.target_group_arn_suffix],
        ["AWS/ApplicationELB", "UnHealthyHostCount", "LoadBalancer", var.alb_arn_suffix, "TargetGroup", var.target_group_arn_suffix]
      ]
      stat = "Average"
    },
    {
      title = "RDS CPU"
      metrics = [
        ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", var.rds_identifier]
      ]
      stat = "Average"
    },
    {
      title = "RDS Database Connections"
      metrics = [
        ["AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", var.rds_identifier]
      ]
      stat = "Average"
    },
    {
      title = "RDS Free Storage"
      metrics = [
        ["AWS/RDS", "FreeStorageSpace", "DBInstanceIdentifier", var.rds_identifier]
      ]
      stat = "Minimum"
    }
  ]
}

resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.name_prefix}-operations"

  dashboard_body = jsonencode({
    widgets = [
      for index, widget in local.dashboard_metrics : {
        type   = "metric"
        x      = (index % 2) * 12
        y      = floor(index / 2) * 6
        width  = 12
        height = 6

        properties = {
          title   = widget.title
          metrics = widget.metrics
          region  = var.aws_region
          stat    = widget.stat
          period  = 60
          view    = "timeSeries"
        }
      }
    ]
  })
}
