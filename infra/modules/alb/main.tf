# ==========================================
# 1. Application Load Balancer
# ==========================================

resource "aws_lb" "main" {
  name               = "${var.name_prefix}-alb"
  internal           = false
  load_balancer_type = "application"
  ip_address_type    = "ipv4"

  # 참조: variables.tf의 public_subnet_ids
  # VPC 모듈에서 생성한 Public Subnet
  subnets = var.public_subnet_ids

  # 참조: variables.tf의 security_group_id
  # Security 모듈에서 생성한 ALB SG
  security_groups = [
    var.security_group_id
  ]

  # 잘못된 HTTP Header 제거
  drop_invalid_header_fields = true

  # HTTP Desync 공격 완화
  desync_mitigation_mode = "defensive"

  # 참조: variables.tf의 deletion_protection
  enable_deletion_protection = var.deletion_protection

  enable_http2 = true
  idle_timeout = 60

  tags = {
    Name = "${var.name_prefix}-alb"
  }
}


# ==========================================
# 2. Target Group
# ==========================================

resource "aws_lb_target_group" "api" {
  name = "${var.name_prefix}-api-tg"

  # 참조: variables.tf의 container_port
  port = var.container_port

  protocol = "HTTP"

  # Fargate Task의 Private IP를 등록
  target_type = "ip"

  # 참조: variables.tf의 vpc_id
  # VPC 모듈에서 생성한 VPC ID
  vpc_id = var.vpc_id

  deregistration_delay = 30

  health_check {
    enabled = true

    # 참조: variables.tf의 health_check_path
    # PostgreSQL 연결 상태까지 확인
    path = var.health_check_path

    protocol = "HTTP"
    port     = "traffic-port"
    matcher  = "200"

    interval            = 30
    timeout             = 10
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name = "${var.name_prefix}-api-tg"
  }
}


# ==========================================
# 3. HTTP Listener
# ==========================================

resource "aws_lb_listener" "http" {

  # 참조: aws_lb.main.arn
  # 위에서 생성한 ALB에 Listener 연결
  load_balancer_arn = aws_lb.main.arn

  port     = 80
  protocol = "HTTP"

  default_action {
    type = "forward"

    # 참조: aws_lb_target_group.api.arn
    # 위에서 생성한 Target Group으로 요청 전달
    target_group_arn = aws_lb_target_group.api.arn
  }
}
