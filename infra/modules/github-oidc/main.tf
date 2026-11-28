# ==========================================
# 1. AWS 계정 및 리전 정보
# ==========================================

data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

data "aws_region" "current" {}


# ==========================================
# 2. Local Configuration
# ==========================================

locals {
  oidc_url      = "https://token.actions.githubusercontent.com"
  oidc_hostname = "token.actions.githubusercontent.com"

  # 참조: variables.tf의 GitHub 계정, Repository, Branch
  # 지정된 Repository의 지정 브랜치만 인증 허용
  oidc_subject = var.github_oidc_subject

  # 참조: 신규 OIDC Provider 또는 기존 Provider ARN
  # create_oidc_provider 값에 따라 선택
  oidc_provider_arn = var.create_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : data.aws_iam_openid_connect_provider.github[0].arn

  # 참조: ECS Cluster ARN에서 Cluster 이름 추출
  cluster_name = element(
    reverse(split("/", var.ecs_cluster_arn)),
    0
  )

  # 참조: AWS 계정, 리전, ECS Cluster 및 Service 이름
  # 특정 ECS Service에만 배포 권한을 부여하기 위한 ARN
  ecs_service_arn = "arn:${data.aws_partition.current.partition}:ecs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:service/${local.cluster_name}/${var.ecs_service_name}"

  # 참조: variables.tf의 task_definition_family
  # 해당 Family의 모든 Revision 조회 허용
  task_definition_arn = "arn:${data.aws_partition.current.partition}:ecs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:task-definition/${var.task_definition_family}:*"
}


# ==========================================
# 3. GitHub OIDC Provider 신규 생성
# ==========================================

resource "aws_iam_openid_connect_provider" "github" {

  # 참조: variables.tf의 create_oidc_provider
  # true일 때만 신규 Provider 생성
  count = var.create_oidc_provider ? 1 : 0

  # 참조: locals.oidc_url
  url = local.oidc_url

  client_id_list = [
    "sts.amazonaws.com"
  ]

  # AWS Provider 6.x에서는 thumbprint_list 생략 가능
  # GitHub OIDC 인증서의 신뢰 검증은 AWS IAM에서 처리

  tags = {
    Name = "${var.name_prefix}-github-oidc"
  }
}


# ==========================================
# 4. 기존 OIDC Provider 참조
# ==========================================

data "aws_iam_openid_connect_provider" "github" {

  # 신규 생성하지 않는 경우에만 기존 Provider 조회
  count = var.create_oidc_provider ? 0 : 1

  # 참조: locals.oidc_url
  url = local.oidc_url
}


# ==========================================
# 5. GitHub OIDC Trust Policy
# ==========================================

data "aws_iam_policy_document" "github_assume_role" {
  statement {
    sid    = "GitHubOIDCAuthentication"
    effect = "Allow"

    actions = [
      "sts:AssumeRoleWithWebIdentity"
    ]

    principals {
      type = "Federated"

      # 참조: locals.oidc_provider_arn
      # 신규 생성 또는 기존 OIDC Provider ARN
      identifiers = [
        local.oidc_provider_arn
      ]
    }

    # Audience 제한
    condition {
      test     = "StringEquals"
      variable = "${local.oidc_hostname}:aud"

      values = [
        "sts.amazonaws.com"
      ]
    }

    # Subject 제한
    # 다른 Repository, Branch, PR 인증 차단
    condition {
      test     = "StringEquals"
      variable = "${local.oidc_hostname}:sub"

      # 참조: locals.oidc_subject
      values = [
        local.oidc_subject
      ]
    }
  }
}


# ==========================================
# 6. GitHub Actions IAM Role
# ==========================================

resource "aws_iam_role" "github_actions" {
  name = "${var.name_prefix}-github-actions"

  # 참조: GitHub OIDC Trust Policy JSON
  assume_role_policy = data.aws_iam_policy_document.github_assume_role.json

  # 임시 자격 증명 최대 세션 시간: 1시간
  max_session_duration = 3600

  tags = {
    Name = "${var.name_prefix}-github-actions"
  }
}


# ==========================================
# 7. GitHub Actions 배포 권한
# ==========================================

data "aws_iam_policy_document" "github_deploy" {

  # ECR 인증 토큰 발급
  # 리소스 단위 제한을 지원하지 않는 API
  statement {
    sid       = "ECRAuthentication"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  # 지정된 Repository에만 이미지 Push 및 Pull 허용
  statement {
    sid    = "ECRImageOperations"
    effect = "Allow"

    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
      "ecr:DescribeImages",
      "ecr:DescribeImageScanFindings",
      "ecr:StartImageScan"
    ]

    # 참조: ECR 모듈에서 전달받은 Repository ARN
    resources = [
      var.ecr_repository_arn
    ]
  }

  # 새로운 ECS Task Definition Revision 등록
  # RegisterTaskDefinition은 리소스 단위 제한 불가
  statement {
    sid    = "RegisterTaskDefinition"
    effect = "Allow"

    actions = [
      "ecs:RegisterTaskDefinition"
    ]

    resources = ["*"]
  }

  # Task Definition 조회
  # 지정된 Task Definition Family로 제한
  statement {
    sid    = "DescribeTaskDefinition"
    effect = "Allow"

    # ECS Task Definition 상세 조회 권한
    actions = ["ecs:DescribeTaskDefinition"]

    # 해당 Action은 리소스 수준 권한 제한을 지원하지 않는다.
    # 따라서 특정 Task Definition ARN 대신 "*"를 사용한다.
    # 조회 권한만 허용하며 수정 및 삭제 권한은 포함하지 않는다.
    resources = ["*"]
  }

  # 지정된 ECS Service 조회 및 배포
  statement {
    sid    = "ECSServiceDeployment"
    effect = "Allow"

    actions = [
      "ecs:DescribeServices",
      "ecs:UpdateService"
    ]

    # 참조: locals.ecs_service_arn
    resources = [
      local.ecs_service_arn
    ]

    # 참조: ECS 모듈의 Cluster ARN
    condition {
      test     = "ArnEquals"
      variable = "ecs:cluster"

      values = [
        var.ecs_cluster_arn
      ]
    }
  }

  # 지정된 IAM Role만 ECS Task에 전달 가능
  statement {
    sid    = "PassECSTaskRoles"
    effect = "Allow"

    actions = [
      "iam:PassRole"
    ]

    # 참조: IAM 모듈의 Execution Role 및 Task Role
    resources = [
      var.execution_role_arn,
      var.task_role_arn
    ]

    # ECS Task 서비스에 전달하는 경우만 허용
    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"

      values = [
        "ecs-tasks.amazonaws.com"
      ]
    }
  }
}


# ==========================================
# 8. IAM Role에 배포 정책 연결
# ==========================================

resource "aws_iam_role_policy" "github_deploy" {
  name = "${var.name_prefix}-github-deploy"

  # 참조: 위에서 생성한 GitHub Actions IAM Role ID
  role = aws_iam_role.github_actions.id

  # 참조: 최소 권한 배포 정책 JSON
  policy = data.aws_iam_policy_document.github_deploy.json
}
