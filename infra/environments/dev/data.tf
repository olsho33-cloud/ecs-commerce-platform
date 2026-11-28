# 현재 AWS 인증 정보의 계정 ID 및 ARN 조회
# 이후 IAM 정책과 ECR ARN 구성에 사용
data "aws_caller_identity" "current" {}

# 현재 AWS 파티션 조회
# 일반 AWS에서는 aws 반환
# IAM 정책 ARN을 하드코딩하지 않기 위해 사용
data "aws_partition" "current" {}
