output "sns_topic_arn" {
  # 생성된 SNS Topic의 ARN
  value = aws_sns_topic.alerts.arn
}

output "dashboard_name" {
  # 생성된 CloudWatch Dashboard 이름
  value = aws_cloudwatch_dashboard.main.dashboard_name
}

output "alarm_names" {
  # for_each로 생성된 모든 Alarm 이름
  value = [
    for alarm in aws_cloudwatch_metric_alarm.main :
    alarm.alarm_name
  ]
}
