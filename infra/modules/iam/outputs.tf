output "execution_role_arn" {
  description = "ECS Execution Role ARN"

  # 참조: aws_iam_role.execution.arn
  value = aws_iam_role.execution.arn
}

output "task_role_arn" {
  description = "ECS Task Role ARN"

  # 참조: aws_iam_role.task.arn
  value = aws_iam_role.task.arn
}
