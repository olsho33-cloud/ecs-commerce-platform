terraform {
  # [수정 가능] Terraform CLI 최소 버전
  required_version = ">= 1.10.0, < 2.0.0"

  required_providers {
    aws = {
      source = "hashicorp/aws"

      # AWS Provider 6.x 사용
      # 실제 설치 버전은 .terraform.lock.hcl에 기록
      version = "~> 6.0"
    }
  }
}
