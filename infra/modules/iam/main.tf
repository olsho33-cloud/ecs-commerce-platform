# ==========================================
# 1. AWS 계정 및 리전 정보
# ==========================================

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

data "aws_partition" "current" {}


# ==========================================
# 2. ECS Trust Policy
# ==========================================

data "aws_iam_policy_document" "ecs_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }

    # 참조: data.aws_caller_identity.current.account_id
    # 현재 AWS 계정에서만 Role 사용 허용
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"

      values = [
        data.aws_caller_identity.current.account_id
      ]
    }

    # 참조: aws_partition, aws_region, aws_caller_identity
    # 현재 계정 및 리전의 ECS 리소스로 제한
    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"

      values = [
        "arn:${data.aws_partition.current.partition}:ecs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:*"
      ]
    }
  }
}


# ==========================================
# 3. ECS Execution Role
# ==========================================

resource "aws_iam_role" "execution" {
  name = "${var.name_prefix}-ecs-execution"

  # 참조: data.aws_iam_policy_document.ecs_assume_role.json
  # ECS Task 서비스가 Role을 Assume할 수 있도록 설정
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json
}


# ==========================================
# 4. Execution Role 최소 권한 정책
# ==========================================

data "aws_iam_policy_document" "execution" {

  # ECR 인증 토큰 발급
  # 해당 API는 리소스 단위 권한 제한을 지원하지 않음
  statement {
    sid       = "ECRAuthentication"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  # 지정된 ECR Repository에서만 이미지 Pull 허용
  statement {
    sid    = "ECRImagePull"
    effect = "Allow"

    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchGetImage"
    ]

    # 참조: variables.tf의 ecr_repository_arn
    # ECR 모듈에서 생성한 Repository ARN
    resources = [
      var.ecr_repository_arn
    ]
  }

  # 지정된 CloudWatch Log Group에만 로그 전송
  statement {
    sid    = "CloudWatchLogging"
    effect = "Allow"

    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]

    # 참조: variables.tf의 log_group_arn
    # Log Group 내부 Log Stream으로 권한 제한
    resources = [
      "${var.log_group_arn}:log-stream:*"
    ]
  }

  # 지정된 RDS Secret만 조회 가능
  statement {
    sid    = "DatabaseSecretAccess"
    effect = "Allow"

    actions = [
      "secretsmanager:GetSecretValue"
    ]

    # 참조: variables.tf의 db_secret_arn
    # RDS가 자동 생성한 Secrets Manager Secret ARN
    resources = [
      var.db_secret_arn
    ]
  }
}


# ==========================================
# 5. Execution Role 정책 연결
# ==========================================

resource "aws_iam_role_policy" "execution" {
  name = "${var.name_prefix}-execution-policy"

  # 참조: aws_iam_role.execution.id
  # 위에서 생성한 Execution Role에 정책 연결
  role = aws_iam_role.execution.id

  # 참조: data.aws_iam_policy_document.execution.json
  # 최소 권한 정책 적용
  policy = data.aws_iam_policy_document.execution.json
}


# ==========================================
# 6. ECS Task Role
# ==========================================

resource "aws_iam_role" "task" {
  name = "${var.name_prefix}-ecs-task"

  # 참조: data.aws_iam_policy_document.ecs_assume_role.json
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json

  # 현재 Flask 앱은 AWS API를 직접 호출하지 않음
  # 따라서 별도의 IAM Permission Policy를 연결하지 않음
}
