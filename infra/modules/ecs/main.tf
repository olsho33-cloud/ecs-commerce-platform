# ==========================================
# 1. Local Configuration
# ==========================================

locals {
  # Task Definition과 Service에서
  # 동일한 컨테이너 이름 사용
  container_name = "api"
}


# ==========================================
# 2. ECS Cluster
# ==========================================

resource "aws_ecs_cluster" "main" {
  name = "${var.name_prefix}-cluster"

  # 실습 비용 절감을 위해 우선 비활성화
  # 모니터링 Phase에서 활성화 예정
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
  family = "${var.name_prefix}-api"

  requires_compatibilities = ["FARGATE"]

  # Fargate 필수 네트워크 모드
  network_mode = "awsvpc"

  # 참조: variables.tf의 task_cpu
  cpu = tostring(var.task_cpu)

  # 참조: variables.tf의 task_memory
  memory = tostring(var.task_memory)

  # 참조: IAM 모듈에서 전달한 Execution Role ARN
  # ECR Pull, Logs, Secret 조회에 사용
  execution_role_arn = var.execution_role_arn

  # 참조: IAM 모듈에서 전달한 Task Role ARN
  # 애플리케이션의 AWS API 권한
  task_role_arn = var.task_role_arn

  runtime_platform {
    operating_system_family = "LINUX"

    # ECR 이미지 linux/amd64와 일치
    cpu_architecture = "X86_64"
  }

  container_definitions = jsonencode([
    {
      # 참조: locals.container_name
      name = local.container_name

      # 참조: variables.tf의 image_uri
      # ECR Repository URL과 이미지 태그
      image = var.image_uri

      essential = true

      # Dockerfile의 Non-root UID/GID 사용
      user = "10001:10001"

      # 초기 배포 호환성을 위해 writable root filesystem
      # 이후 writable volume 분리 후 true 적용 권장
      readonlyRootFilesystem = false

      linuxParameters = {
        capabilities = {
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

      # 일반 환경변수
      # 비밀번호는 여기에 작성하지 않음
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
          # PostgreSQL TLS 연결 강제
          name  = "DB_SSLMODE"
          value = "require"
        }
      ]

      # ====================================
      # Secrets Manager 환경변수 주입
      # ====================================

      secrets = [
        {
          name = "DB_PASSWORD"

          # 참조: variables.tf의 db_secret_arn
          # RDS가 생성한 Secret의 password JSON Key만 주입
          # 실제 비밀번호는 Terraform State에 저장하지 않음
          valueFrom = "${var.db_secret_arn}:password::"
        }
      ]

      # ====================================
      # Container Health Check
      # ====================================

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

      # ====================================
      # CloudWatch Logs
      # ====================================

      logConfiguration = {
        logDriver = "awslogs"

        options = {
          # 참조: 환경에서 생성한 CloudWatch Log Group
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

  # 참조: aws_ecs_cluster.main.id
  # 위에서 생성한 ECS Cluster
  cluster = aws_ecs_cluster.main.id

  # 참조: aws_ecs_task_definition.api.arn
  # 실행할 Task Definition 및 Revision
  task_definition = aws_ecs_task_definition.api.arn

  # 참조: variables.tf의 desired_count
  desired_count = var.desired_count

  launch_type      = "FARGATE"
  platform_version = "1.4.0"

  enable_execute_command = false

  # 배포 중 기존 Task를 유지하고
  # 신규 Task를 추가 실행할 수 있도록 설정
  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  # DB 연결 및 초기 애플리케이션 실행 대기
  health_check_grace_period_seconds = 120

  # 배포 실패 감지 및 이전 정상 배포로 롤백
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

    # 보안: ECS Task에 Public IP 할당 금지
    assign_public_ip = false
  }

  load_balancer {

    # 참조: ALB 모듈의 target_group_arn
    # ECS Task IP를 Target Group에 자동 등록
    target_group_arn = var.target_group_arn

    # 참조: locals.container_name
    # Task Definition의 컨테이너 이름과 일치
    container_name = local.container_name

    # 참조: variables.tf의 container_port
    container_port = var.container_port
  }

  # Task Definition의 태그를 실행 Task에 전달
  propagate_tags          = "TASK_DEFINITION"
  enable_ecs_managed_tags = true

  # Apply 이후 별도 CLI 명령으로 안정화 확인
  wait_for_steady_state = false

  tags = {
    Name = "${var.name_prefix}-api"
  }
}
