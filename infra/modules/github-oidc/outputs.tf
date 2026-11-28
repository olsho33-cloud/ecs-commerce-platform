output "role_arn" {
  description = "GitHub Actions IAM Role ARN"

  # 참조: aws_iam_role.github_actions.arn
  value = aws_iam_role.github_actions.arn
}

output "role_name" {
  description = "GitHub Actions IAM Role 이름"

  # 참조: aws_iam_role.github_actions.name
  value = aws_iam_role.github_actions.name
}

output "oidc_provider_arn" {
  description = "GitHub OIDC Provider ARN"

  # 참조: locals.oidc_provider_arn
  value = local.oidc_provider_arn
}

output "oidc_subject" {
  description = "AWS 인증을 허용하는 GitHub OIDC Subject"

  # 참조: locals.oidc_subject
  value = local.oidc_subject
}
