# ==========================================
# 1. RDS Subnet Group
# ==========================================

resource "aws_db_subnet_group" "main" {
  name = "${var.name_prefix}-db-subnets"

  # 참조: variables.tf의 subnet_ids
  # 환경 모듈에서 전달한 Private DB Subnet 2개
  subnet_ids = var.subnet_ids

  tags = {
    Name = "${var.name_prefix}-db-subnets"
  }
}


# ==========================================
# 2. PostgreSQL Parameter Group
# ==========================================

resource "aws_db_parameter_group" "postgres" {
  name = "${var.name_prefix}-postgres"

  # 참조: variables.tf의 engine_version
  # PostgreSQL 16이면 postgres16 사용
  family = "postgres${var.engine_version}"

  parameter {
    # 보안: DB 연결 시 TLS 사용 강제
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "pending-reboot"
  }

  parameter {
    # DB 연결 로그 기록
    name  = "log_connections"
    value = "1"
  }

  parameter {
    # DB 연결 종료 로그 기록
    name  = "log_disconnections"
    value = "1"
  }

  parameter {
    # 1초 이상 걸리는 쿼리 기록
    name  = "log_min_duration_statement"
    value = "1000"
  }
}


# ==========================================
# 3. RDS PostgreSQL
# ==========================================

resource "aws_db_instance" "postgres" {
  identifier = "${var.name_prefix}-postgres"

  engine = "postgres"

  # 참조: variables.tf의 engine_version
  engine_version = var.engine_version

  # [수정 가능] RDS 인스턴스 사양
  instance_class = var.instance_class

  allocated_storage     = 20
  max_allocated_storage = 50
  storage_type          = "gp3"

  # 보안: 저장 데이터 암호화
  storage_encrypted = true

  # 참조: variables.tf의 db_name
  db_name = var.db_name

  # 참조: variables.tf의 db_username
  username = var.db_username

  # AWS가 비밀번호를 생성하고
  # Secrets Manager에서 자동 관리
  manage_master_user_password = true

  # 참조: variables.tf의 db_port
  port = var.db_port

  # 참조: aws_db_subnet_group.main.name
  # Private DB Subnet Group에 RDS 배치
  db_subnet_group_name = aws_db_subnet_group.main.name

  # 참조: variables.tf의 security_group_id
  # Security 모듈에서 생성한 RDS SG
  vpc_security_group_ids = [
    var.security_group_id
  ]

  # 참조: aws_db_parameter_group.postgres.name
  parameter_group_name = aws_db_parameter_group.postgres.name

  # 보안: 인터넷에서 직접 DB 접근 금지
  publicly_accessible = false

  # [수정 가능] 실습에서는 Single-AZ
  multi_az = var.multi_az

  # 자동 백업
  backup_retention_period = 1

  # UTC 기준 시간
  backup_window      = "18:00-19:00"
  maintenance_window = "sun:19:00-sun:20:00"

  auto_minor_version_upgrade = true

  # PostgreSQL 로그를 CloudWatch Logs로 전송
  enabled_cloudwatch_logs_exports = [
    "postgresql",
    "upgrade"
  ]

  # 실습 비용 절감을 위해 Enhanced Monitoring 비활성화
  monitoring_interval = 0

  # 참조: variables.tf의 deletion_protection
  deletion_protection = var.deletion_protection

  # 실습 종료 시 불필요한 Snapshot 비용 방지
  # 운영 환경에서는 false 및 Snapshot 이름 설정 권장
  skip_final_snapshot = true

  delete_automated_backups = true

  copy_tags_to_snapshot = true

  # 실습에서는 변경사항 즉시 적용
  apply_immediately = true

  tags = {
    Name = "${var.name_prefix}-postgres"
  }
}
