# ==========================================
# 1. VPC
# ==========================================

resource "aws_vpc" "main" {
  # 참조: variables.tf의 vpc_cidr 변수
  cidr_block = var.vpc_cidr

  # ECR, RDS 등 AWS 서비스 DNS 조회에 필요
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.name_prefix}-vpc"
  }
}


# ==========================================
# 2. Internet Gateway
# ==========================================

resource "aws_internet_gateway" "main" {
  # 참조: aws_vpc.main의 id 속성
  # 생성한 VPC에 Internet Gateway 연결
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.name_prefix}-igw"
  }
}


# ==========================================
# 3. Public Subnets
# ==========================================

resource "aws_subnet" "public" {
  # 참조: availability_zones 변수의 원소 개수
  # AZ가 2개이므로 Subnet 2개 생성
  count = length(var.availability_zones)

  # 참조: aws_vpc.main.id
  vpc_id = aws_vpc.main.id

  # [수정 가능] /16 VPC를 /24 Subnet으로 분할
  # count.index가 0, 1이므로
  # 10.20.0.0/24, 10.20.1.0/24 생성
  cidr_block = cidrsubnet(var.vpc_cidr, 8, count.index)

  # 참조: availability_zones 리스트의 현재 인덱스
  availability_zone = var.availability_zones[count.index]

  # 보안: 인스턴스에 Public IP 자동 할당 방지
  # ALB와 NAT Gateway는 별도로 Public IP 사용 가능
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.name_prefix}-public-${count.index + 1}"
    Tier = "public"
  }
}


# ==========================================
# 4. Private Application Subnets
# ==========================================

resource "aws_subnet" "private_app" {
  count = length(var.availability_zones)

  # 참조: aws_vpc.main의 id 속성
  vpc_id = aws_vpc.main.id

  # [수정 가능] 10.20.10.0/24, 10.20.11.0/24
  cidr_block = cidrsubnet(
    var.vpc_cidr,
    8,
    count.index + 10
  )

  # 참조: availability_zones 변수
  availability_zone = var.availability_zones[count.index]

  # ECS Task에 Public IP 자동 할당 방지
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.name_prefix}-private-app-${count.index + 1}"
    Tier = "application"
  }
}


# ==========================================
# 5. Private Database Subnets
# ==========================================

resource "aws_subnet" "private_db" {
  count = length(var.availability_zones)

  # 참조: aws_vpc.main의 id 속성
  vpc_id = aws_vpc.main.id

  # [수정 가능] 10.20.20.0/24, 10.20.21.0/24
  cidr_block = cidrsubnet(
    var.vpc_cidr,
    8,
    count.index + 20
  )

  # 참조: availability_zones 변수
  availability_zone = var.availability_zones[count.index]

  map_public_ip_on_launch = false

  tags = {
    Name = "${var.name_prefix}-private-db-${count.index + 1}"
    Tier = "database"
  }
}


# ==========================================
# 6. Elastic IP
# ==========================================

resource "aws_eip" "nat" {
  # NAT Gateway를 활성화한 경우에만 생성
  count = var.enable_nat_gateway ? 1 : 0

  domain = "vpc"

  # 참조: aws_internet_gateway.main 리소스
  # Internet Gateway 생성 이후 EIP 생성
  depends_on = [aws_internet_gateway.main]

  tags = {
    Name = "${var.name_prefix}-nat-eip"
  }
}


# ==========================================
# 7. NAT Gateway
# ==========================================

resource "aws_nat_gateway" "main" {
  count = var.enable_nat_gateway ? 1 : 0

  # 참조: aws_eip.nat[0]의 id 속성
  # NAT Gateway에 고정 Public IPv4 연결
  allocation_id = aws_eip.nat[0].id

  # 참조: aws_subnet.public[0]의 id 속성
  # 첫 번째 Public Subnet에 NAT Gateway 배치
  subnet_id = aws_subnet.public[0].id

  connectivity_type = "public"

  # 참조: Internet Gateway 리소스
  # IGW가 연결된 후 NAT Gateway 생성
  depends_on = [aws_internet_gateway.main]

  tags = {
    Name = "${var.name_prefix}-nat"
  }
}


# ==========================================
# 8. Public Route Table
# ==========================================

resource "aws_route_table" "public" {
  # 참조: aws_vpc.main의 id 속성
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.name_prefix}-public-rt"
  }
}

resource "aws_route" "public_internet" {
  # 참조: aws_route_table.public의 id 속성
  route_table_id = aws_route_table.public.id

  destination_cidr_block = "0.0.0.0/0"

  # 참조: aws_internet_gateway.main의 id 속성
  # 외부 인터넷 트래픽을 IGW로 전달
  gateway_id = aws_internet_gateway.main.id
}

resource "aws_route_table_association" "public" {
  count = length(var.availability_zones)

  # 참조: aws_subnet.public의 각 Subnet ID
  subnet_id = aws_subnet.public[count.index].id

  # 참조: aws_route_table.public의 id 속성
  # Public Subnet 2개에 동일한 Route Table 연결
  route_table_id = aws_route_table.public.id
}


# ==========================================
# 9. Private Application Route Table
# ==========================================

resource "aws_route_table" "private_app" {
  # 참조: aws_vpc.main의 id 속성
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.name_prefix}-private-app-rt"
  }
}

resource "aws_route" "private_app_nat" {
  count = var.enable_nat_gateway ? 1 : 0

  # 참조: aws_route_table.private_app의 id 속성
  route_table_id = aws_route_table.private_app.id

  destination_cidr_block = "0.0.0.0/0"

  # 참조: aws_nat_gateway.main[0]의 id 속성
  # ECS의 외부 통신은 NAT Gateway를 경유
  nat_gateway_id = aws_nat_gateway.main[0].id
}

resource "aws_route_table_association" "private_app" {
  count = length(var.availability_zones)

  # 참조: aws_subnet.private_app의 각 Subnet ID
  subnet_id = aws_subnet.private_app[count.index].id

  # 참조: aws_route_table.private_app의 id 속성
  route_table_id = aws_route_table.private_app.id
}


# ==========================================
# 10. Private Database Route Table
# ==========================================

resource "aws_route_table" "private_db" {
  # 참조: aws_vpc.main의 id 속성
  vpc_id = aws_vpc.main.id

  # 보안: DB Subnet에는 인터넷 기본 경로를 추가하지 않음
  # VPC 내부 local Route만 사용

  tags = {
    Name = "${var.name_prefix}-private-db-rt"
  }
}

resource "aws_route_table_association" "private_db" {
  count = length(var.availability_zones)

  # 참조: aws_subnet.private_db의 각 Subnet ID
  subnet_id = aws_subnet.private_db[count.index].id

  # 참조: aws_route_table.private_db의 id 속성
  route_table_id = aws_route_table.private_db.id
}
