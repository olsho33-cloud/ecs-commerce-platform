# ==========================================
# 1. ECR Repository
# ==========================================

resource "aws_ecr_repository" "api" {
  # 참조: variables.tf의 name_prefix
  name = "${var.name_prefix}-api"

  # 보안: 기존 이미지 태그 덮어쓰기 방지
  image_tag_mutability = "IMMUTABLE"

  # 실수로 이미지가 포함된 Repository 삭제 방지
  force_delete = false

  image_scanning_configuration {
    # 이미지 Push 시 취약점 검사
    scan_on_push = true
  }

  encryption_configuration {
    # 비용 절감을 위해 AES256 암호화 사용
    encryption_type = "AES256"
  }

  tags = {
    Name = "${var.name_prefix}-api"
  }
}


# ==========================================
# 2. ECR Lifecycle Policy
# ==========================================

resource "aws_ecr_lifecycle_policy" "api" {
  # 참조: aws_ecr_repository.api의 name 속성
  repository = aws_ecr_repository.api.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Remove old untagged images"

        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }

        action = {
          type = "expire"
        }
      },
      {
        rulePriority = 2
        description  = "Limit total image count"

        selection = {
          tagStatus = "any"
          countType = "imageCountMoreThan"

          # 참조: variables.tf의 max_image_count
          countNumber = var.max_image_count
        }

        action = {
          type = "expire"
        }
      }
    ]
  })
}
