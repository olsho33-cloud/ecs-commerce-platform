output "alb_security_group_id" {
  description = "ALB에 연결할 Security Group ID"

  # 참조: aws_security_group.alb.id
  value = aws_security_group.alb.id
}

output "ecs_security_group_id" {
  description = "ECS Task에 연결할 Security Group ID"

  # 참조: aws_security_group.ecs.id
  value = aws_security_group.ecs.id
}

output "rds_security_group_id" {
  description = "RDS에 연결할 Security Group ID"

  # 참조: aws_security_group.rds.id
  value = aws_security_group.rds.id
}
