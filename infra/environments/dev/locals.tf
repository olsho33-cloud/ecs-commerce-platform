locals {
  # 참조:
  # var.project_name = variables.tf의 project_name
  # var.environment  = variables.tf의 environment
  #
  # 결과 예시: ecs-commerce-dev
  # 모든 AWS 리소스 이름의 공통 접두사로 사용
  name_prefix = "${var.project_name}-${var.environment}"
}
