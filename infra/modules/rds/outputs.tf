output "db_identifier" {
  description = "RDS 인스턴스 식별자"

  # 참조: aws_db_instance.postgres.identifier
  value = aws_db_instance.postgres.identifier
}

output "db_address" {
  description = "PostgreSQL 연결용 DNS 주소"

  # 참조: aws_db_instance.postgres.address
  # 포트가 포함되지 않은 호스트 주소
  value = aws_db_instance.postgres.address
}

output "db_endpoint" {
  description = "RDS Endpoint 및 포트"

  # 참조: aws_db_instance.postgres.endpoint
  value = aws_db_instance.postgres.endpoint
}

output "db_port" {
  description = "PostgreSQL 포트"

  # 참조: aws_db_instance.postgres.port
  value = aws_db_instance.postgres.port
}

output "db_name" {
  description = "PostgreSQL 데이터베이스 이름"

  # 참조: aws_db_instance.postgres.db_name
  value = aws_db_instance.postgres.db_name
}

output "db_username" {
  description = "PostgreSQL 사용자 이름"

  # 참조: aws_db_instance.postgres.username
  value = aws_db_instance.postgres.username
}

output "db_secret_arn" {
  description = "RDS가 관리하는 Secrets Manager Secret ARN"

  # 참조: aws_db_instance.postgres의 master_user_secret
  # 첫 번째 Secret 객체의 secret_arn 속성
  # 실제 비밀번호가 아닌 Secret 식별자만 반환
  value = aws_db_instance.postgres.master_user_secret[0].secret_arn
}
