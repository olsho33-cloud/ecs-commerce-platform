# ==========================================
# 1. Local Configuration
# ==========================================

locals {
  container_name = "api"
}


# ==========================================
# 2. ECS Cluster
# ==========================================

resource "aws_ecs_cluster" "main" {
  name = "${var.name_prefix}-cluster"

  # Container Insights는 Phase 6에서 검토
  setting {
    name  = "containerInsights"
    value = "disabled"
  }

  tags = {
    Name = "${var.name_prefix}-cluster"
  }
}


# ==========================================
# 3. ECS Task Definition
# ==========================================

resource "aws_ecs_task_definition" "api" {
  family                   = "${var.name_prefix}-api"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"

  # 참조: variables.tf의 CPU 및 Memory 설정
  cpu    = tostring(var.task_cpu)
  memory = tostring(var.task_memory)

  # 참조: IAM 모듈의 aws_iam_role.execution.arn
  execution_role_arn = var.execution_role_arn

  # 참조: IAM 모듈의 aws_iam_role.task.arn
  task_role_arn = var.task_role_arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  container_definitions = jsonencode([
    {
      # 참조: locals.container_name
      name = local.container_name

      # 참조: ECR Repository URL과 이미지 태그
      # Terraform 최초 배포에 사용되는 이미지
      image = var.image_uri

      essential      = true
      volumesFrom    = []
      systemControls = []
      mountPoints    = []

      # Dockerfile에서 생성한 Non-root 사용자
      user = "10001:10001"

      # 기존 애플리케이션 호환성을 위해 유지
      readonlyRootFilesystem = false

      linuxParameters = {
        capabilities = {
          add  = []
          drop = ["ALL"]
        }
      }

      portMappings = [
        {
          # 참조: variables.tf의 container_port
          containerPort = var.container_port
          hostPort      = var.container_port
          protocol      = "tcp"
        }
      ]

      environment = [
        {
          name  = "APP_NAME"
          value = "ecs-commerce-api"
        },
        {
          name  = "APP_VERSION"
          value = var.image_tag
        },
        {
          name  = "APP_ENV"
          value = var.environment
        },
        {
          name  = "LOG_LEVEL"
          value = "INFO"
        },
        {
          name  = "DATABASE_ENABLED"
          value = "true"
        },
        {
          # 참조: RDS 모듈의 db_address
          name  = "DB_HOST"
          value = var.db_host
        },
        {
          # 참조: RDS 모듈의 db_port
          name  = "DB_PORT"
          value = tostring(var.db_port)
        },
        {
          # 참조: RDS 모듈의 db_name
          name  = "DB_NAME"
          value = var.db_name
        },
        {
          # 참조: RDS 모듈의 db_username
          name  = "DB_USER"
          value = var.db_username
        },
        {
          name  = "DB_SSLMODE"
          value = "require"
        }
      ]

      secrets = [
        {
          name = "DB_PASSWORD"

          # 참조: RDS 모듈의 db_secret_arn
          # Secrets Manager JSON의 password 항목만 주입
          valueFrom = "${var.db_secret_arn}:password::"
        }
      ]

      healthCheck = {
        command = [
          "CMD-SHELL",
          "python -c \"import urllib.request; urllib.request.urlopen('http://127.0.0.1:${var.container_port}/health', timeout=3)\" || exit 1"
        ]

        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 60
      }

      logConfiguration = {
        logDriver = "awslogs"

        options = {
          # 참조: aws_cloudwatch_log_group.ecs.name
          awslogs-group = var.log_group_name

          # 참조: variables.tf의 aws_region
          awslogs-region = var.aws_region

          awslogs-stream-prefix = "ecs"
          mode                  = "non-blocking"
          max-buffer-size       = "10m"
        }
      }

      stopTimeout = 30
    }
  ])

  tags = {
    Name = "${var.name_prefix}-api"
  }
}


# ==========================================
# 4. ECS Service
# ==========================================

resource "aws_ecs_service" "api" {
  name = "${var.name_prefix}-api"

  # 참조: 위에서 생성한 ECS Cluster ID
  cluster = aws_ecs_cluster.main.id

  # 참조: 위에서 생성한 Task Definition ARN
  # 최초 배포에 사용하며 이후 Revision은 CI/CD에서 관리
  task_definition = aws_ecs_task_definition.api.arn

  # 참조: variables.tf의 desired_count
  desired_count = var.desired_count

  launch_type      = "FARGATE"
  platform_version = "1.4.0"

  enable_execute_command = false

  # Rolling Deployment 설정
  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  health_check_grace_period_seconds = 120

  # 배포 실패 시 이전 정상 배포로 자동 복구
  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  network_configuration {
    # 참조: VPC 모듈의 private_app_subnet_ids
    subnets = var.private_subnet_ids

    # 참조: Security 모듈의 ecs_security_group_id
    security_groups = [
      var.security_group_id
    ]

    assign_public_ip = false
  }

  load_balancer {
    # 참조: ALB 모듈의 aws_lb_target_group.api.arn
    target_group_arn = var.target_group_arn

    # 참조: locals.container_name
    container_name = local.container_name

    # 참조: variables.tf의 container_port
    container_port = var.container_port
  }

  propagate_tags          = "TASK_DEFINITION"
  enable_ecs_managed_tags = true
  wait_for_steady_state   = false

  # ========================================
  # CI/CD와 Terraform의 관리 범위 분리
  # ========================================

  lifecycle {
    # GitHub Actions가 변경한 Task Definition을
    # Terraform Apply가 이전 Revision으로 되돌리지 않도록 설정
    ignore_changes = [
      task_definition,
      desired_count
    ]
  }

  tags = {
    Name = "${var.name_prefix}-api"
  }
}
