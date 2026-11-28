output "alb_dns_name" {
  description = "외부에서 접근할 ALB DNS 주소"

  # 참조: aws_lb.main.dns_name
  value = aws_lb.main.dns_name
}

output "alb_arn" {
  description = "ALB ARN"

  # 참조: aws_lb.main.arn
  value = aws_lb.main.arn
}

output "target_group_arn" {
  description = "ECS Service에 연결할 Target Group ARN"

  # 참조: aws_lb_target_group.api.arn
  value = aws_lb_target_group.api.arn
}

output "listener_arn" {
  description = "ALB HTTP Listener ARN"

  # 참조: aws_lb_listener.http.arn
  value = aws_lb_listener.http.arn
}
