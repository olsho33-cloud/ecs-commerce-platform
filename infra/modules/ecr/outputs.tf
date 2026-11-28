output "repository_name" {
  description = "ECR Repository 이름"

  # 참조: aws_ecr_repository.api.name
  value = aws_ecr_repository.api.name
}

output "repository_url" {
  description = "Docker Image Push 및 Pull에 사용할 URL"

  # 참조: aws_ecr_repository.api.repository_url
  value = aws_ecr_repository.api.repository_url
}

output "repository_arn" {
  description = "ECS IAM 정책에 사용할 ECR ARN"

  # 참조: aws_ecr_repository.api.arn
  value = aws_ecr_repository.api.arn
}
