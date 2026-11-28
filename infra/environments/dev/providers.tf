provider "aws" {
  # 참조: variables.tf의 variable "aws_region"
  # AWS 리소스가 생성될 리전
  region = var.aws_region

  # 참조: variables.tf의 variable "aws_profile"
  # 로컬에서는 project 프로파일 사용
  # 이후 GitHub Actions에서는 null로 설정하여
  # OIDC로 발급된 환경변수 인증 정보 사용
  profile = var.aws_profile

  default_tags {
    tags = {
      # 참조: variables.tf의 프로젝트 이름 변수
      Project = var.project_name

      # 참조: variables.tf의 환경 이름 변수
      Environment = var.environment

      ManagedBy = "Terraform"
    }
  }
}
