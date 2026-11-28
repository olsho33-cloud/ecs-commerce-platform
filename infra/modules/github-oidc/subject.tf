# CUSTOMIZE:
# GitHub OIDC 토큰에서 실제 발급되는 Subject를 지정한다.
#
# 기존 형식:
# repo:OWNER/REPOSITORY:ref:refs/heads/main
#
# 2026년 7월 15일 이후 신규 Repository 형식:
# repo:OWNER@OWNER_ID/REPOSITORY@REPO_ID:ref:refs/heads/main

variable "github_oidc_subject" {
  description = "GitHub OIDC 토큰의 정확한 Subject"
  type        = string
}
