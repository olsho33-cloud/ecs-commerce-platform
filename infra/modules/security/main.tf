# ==========================================
# 1. Security Group 생성
# ==========================================

resource "aws_security_group" "alb" {
  name_prefix = "${var.name_prefix}-alb-"
  description = "Security group for public ALB"

  # 참조: 환경 모듈에서 전달받은 VPC ID
  vpc_id = var.vpc_id

  # 규칙은 별도 Security Group Rule 리소스로 관리
  tags = {
    Name = "${var.name_prefix}-alb-sg"
  }
}

resource "aws_security_group" "ecs" {
  name_prefix = "${var.name_prefix}-ecs-"
  description = "Security group for private ECS tasks"

  # 참조: variables.tf의 vpc_id
  vpc_id = var.vpc_id

  tags = {
    Name = "${var.name_prefix}-ecs-sg"
  }
}

resource "aws_security_group" "rds" {
  name_prefix = "${var.name_prefix}-rds-"
  description = "Security group for private PostgreSQL"

  # 참조: variables.tf의 vpc_id
  vpc_id = var.vpc_id

  tags = {
    Name = "${var.name_prefix}-rds-sg"
  }
}


# ==========================================
# 2. ALB Ingress
# ==========================================

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  for_each = var.allowed_ingress_cidrs

  # 참조: aws_security_group.alb의 id 속성
  security_group_id = aws_security_group.alb.id

  description = "Allow HTTP from approved CIDRs"

  # [수정 가능] 접근 허용 CIDR
  cidr_ipv4 = each.value

  ip_protocol = "tcp"
  from_port   = 80
  to_port     = 80
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  # HTTPS를 활성화한 경우에만 규칙 생성
  for_each = var.enable_https ? var.allowed_ingress_cidrs : toset([])

  # 참조: aws_security_group.alb의 id 속성
  security_group_id = aws_security_group.alb.id

  description = "Allow HTTPS from approved CIDRs"

  cidr_ipv4   = each.value
  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}


# ==========================================
# 3. ALB Egress -> ECS
# ==========================================

resource "aws_vpc_security_group_egress_rule" "alb_to_ecs" {
  # 참조: aws_security_group.alb의 id 속성
  security_group_id = aws_security_group.alb.id

  # 참조: aws_security_group.ecs의 id 속성
  # ALB에서 ECS Security Group으로만 통신 허용
  referenced_security_group_id = aws_security_group.ecs.id

  description = "Allow ALB to reach ECS application"

  ip_protocol = "tcp"
  from_port   = var.container_port
  to_port     = var.container_port
}


# ==========================================
# 4. ECS Ingress <- ALB
# ==========================================

resource "aws_vpc_security_group_ingress_rule" "ecs_from_alb" {
  # 참조: aws_security_group.ecs의 id 속성
  security_group_id = aws_security_group.ecs.id

  # 참조: aws_security_group.alb의 id 속성
  # ALB에서 들어오는 요청만 허용
  referenced_security_group_id = aws_security_group.alb.id

  description = "Allow application traffic from ALB"

  ip_protocol = "tcp"
  from_port   = var.container_port
  to_port     = var.container_port
}


# ==========================================
# 5. ECS Egress -> AWS APIs
# ==========================================

resource "aws_vpc_security_group_egress_rule" "ecs_https" {
  # 참조: aws_security_group.ecs의 id 속성
  security_group_id = aws_security_group.ecs.id

  # ECR 이미지 다운로드, CloudWatch Logs,
  # Secrets Manager 등의 HTTPS 통신에 사용
  description = "Allow HTTPS to AWS APIs via NAT"

  # 보안: 전체 프로토콜이 아닌 TCP 443만 허용
  # 목적지 제한은 추후 VPC Endpoint 도입 시 강화 가능
  cidr_ipv4 = "0.0.0.0/0"

  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}


# ==========================================
# 6. ECS Egress -> RDS
# ==========================================

resource "aws_vpc_security_group_egress_rule" "ecs_to_rds" {
  # 참조: aws_security_group.ecs의 id 속성
  security_group_id = aws_security_group.ecs.id

  # 참조: aws_security_group.rds의 id 속성
  # RDS Security Group으로만 DB 연결 허용
  referenced_security_group_id = aws_security_group.rds.id

  description = "Allow ECS to connect to PostgreSQL"

  ip_protocol = "tcp"
  from_port   = var.database_port
  to_port     = var.database_port
}


# ==========================================
# 7. RDS Ingress <- ECS
# ==========================================

resource "aws_vpc_security_group_ingress_rule" "rds_from_ecs" {
  # 참조: aws_security_group.rds의 id 속성
  security_group_id = aws_security_group.rds.id

  # 참조: aws_security_group.ecs의 id 속성
  # ECS Task에서 들어오는 DB 연결만 허용
  referenced_security_group_id = aws_security_group.ecs.id

  description = "Allow PostgreSQL traffic from ECS"

  ip_protocol = "tcp"
  from_port   = var.database_port
  to_port     = var.database_port
}

# RDS Egress는 별도로 허용하지 않음
# Security Group은 Stateful이므로
# 허용된 Ingress 요청의 응답 트래픽은 자동 허용
