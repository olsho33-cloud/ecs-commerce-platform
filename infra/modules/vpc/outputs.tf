output "vpc_id" {
  description = "생성한 VPC ID"

  # 참조: aws_vpc.main의 id 속성
  value = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "ALB를 배치할 Public Subnet ID 목록"

  # 참조: aws_subnet.public의 모든 id 속성
  value = aws_subnet.public[*].id
}

output "private_app_subnet_ids" {
  description = "ECS를 배치할 Private Subnet ID 목록"

  # 참조: aws_subnet.private_app의 모든 id 속성
  value = aws_subnet.private_app[*].id
}

output "private_db_subnet_ids" {
  description = "RDS를 배치할 Private Subnet ID 목록"

  # 참조: aws_subnet.private_db의 모든 id 속성
  value = aws_subnet.private_db[*].id
}

output "nat_gateway_id" {
  description = "NAT Gateway ID"

  # 참조: aws_nat_gateway.main[0].id
  # NAT Gateway를 생성하지 않았다면 null 반환
  value = try(aws_nat_gateway.main[0].id, null)
}

output "private_app_route_table_id" {
  description = "향후 VPC Endpoint 연결에 사용할 Route Table"

  # 참조: aws_route_table.private_app의 id 속성
  value = aws_route_table.private_app.id
}
