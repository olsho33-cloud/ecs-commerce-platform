terraform {
  required_version = ">= 1.10.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  # [수정 가능] AWS 리전과 로컬 프로파일
  region  = "ap-northeast-2"
  profile = "project"

  default_tags {
    tags = {
      Project   = "ecs-commerce"
      ManagedBy = "Terraform"
      Purpose   = "RemoteState"
    }
  }
}

# 현재 AWS 계정 정보 조회
data "aws_caller_identity" "current" {}


# ==========================================
# 1. Terraform State Bucket
# ==========================================

resource "aws_s3_bucket" "terraform_state" {
  # 참조: data.aws_caller_identity.current.account_id
  # 계정 ID를 포함하여 Bucket 이름 충돌 가능성 감소
  bucket = "ecs-commerce-tfstate-${data.aws_caller_identity.current.account_id}-apne2"

  # 보안: 객체가 있는 Bucket 강제 삭제 방지
  force_destroy = false

  lifecycle {
    # 실수로 State Bucket 삭제 방지
    prevent_destroy = true
  }
}


# ==========================================
# 2. Versioning
# ==========================================

resource "aws_s3_bucket_versioning" "state" {
  # 참조: aws_s3_bucket.terraform_state의 id 속성
  bucket = aws_s3_bucket.terraform_state.id

  versioning_configuration {
    status = "Enabled"
  }
}


# ==========================================
# 3. Server-side Encryption
# ==========================================

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  # 참조: aws_s3_bucket.terraform_state의 id 속성
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    apply_server_side_encryption_by_default {
      # 비용 절감을 위해 SSE-S3 사용
      sse_algorithm = "AES256"
    }
  }
}


# ==========================================
# 4. Public Access Block
# ==========================================

resource "aws_s3_bucket_public_access_block" "state" {
  # 참조: aws_s3_bucket.terraform_state의 id 속성
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}


# ==========================================
# 5. Object Ownership
# ==========================================

resource "aws_s3_bucket_ownership_controls" "state" {
  # 참조: aws_s3_bucket.terraform_state의 id 속성
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    # ACL 비활성화 및 Bucket 소유권 강제
    object_ownership = "BucketOwnerEnforced"
  }
}


# ==========================================
# 6. HTTPS 강제 정책
# ==========================================

data "aws_iam_policy_document" "state" {
  statement {
    sid    = "DenyInsecureTransport"
    effect = "Deny"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = ["s3:*"]

    # 참조: aws_s3_bucket.terraform_state의 arn 속성
    # Bucket 자체와 내부 모든 객체에 정책 적용
    resources = [
      aws_s3_bucket.terraform_state.arn,
      "${aws_s3_bucket.terraform_state.arn}/*"
    ]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "state" {
  # 참조: aws_s3_bucket.terraform_state의 id 속성
  bucket = aws_s3_bucket.terraform_state.id

  # 참조: data.aws_iam_policy_document.state의 json 속성
  policy = data.aws_iam_policy_document.state.json

  # 참조: Public Access Block 리소스
  # 외부 접근 차단 설정 이후 정책 적용
  depends_on = [
    aws_s3_bucket_public_access_block.state
  ]
}


# ==========================================
# 7. Outputs
# ==========================================

output "state_bucket_name" {
  # 참조: aws_s3_bucket.terraform_state의 bucket 속성
  value = aws_s3_bucket.terraform_state.bucket
}

output "state_bucket_arn" {
  # 참조: aws_s3_bucket.terraform_state의 arn 속성
  value = aws_s3_bucket.terraform_state.arn
}
