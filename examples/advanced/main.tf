# examples/advanced/main.tf
#
# Advanced example: ACM Private CA as trust anchor, session policy scoping
# permissions, and Subject CN restriction on the IAM role trust policy.
# Mirrors a production setup in a regulated environment (e.g. fintech).

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# ── Assume an existing ACM Private CA is already provisioned ──────────────────
# In a real setup this would be a data source or passed as a variable.

data "aws_acmpca_certificate_authority" "this" {
  arn = var.acm_pca_arn
}

# ── Session policy: restrict to specific S3 bucket ────────────────────────────

data "aws_iam_policy_document" "session_policy" {
  statement {
    sid    = "RestrictToBucket"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:ListBucket",
    ]
    resources = [
      "arn:aws:s3:::${var.s3_bucket_name}",
      "arn:aws:s3:::${var.s3_bucket_name}/*",
    ]
  }
}

# ── Role inline policy (broader permissions, scoped down by session policy) ───

data "aws_iam_policy_document" "role_policy" {
  statement {
    sid       = "S3FullAccess"
    effect    = "Allow"
    actions   = ["s3:*"]
    resources = ["*"]
  }
}

# ── Module ────────────────────────────────────────────────────────────────────

module "iam_roles_anywhere" {
  source = "../../"

  name_prefix = var.name_prefix

  # Trust anchor: ACM Private CA
  trust_anchor_source_type = "AWS_ACM_PCA"
  trust_anchor_acm_pca_arn = data.aws_acmpca_certificate_authority.this.arn
  trust_anchor_enabled     = true

  # IAM role with Subject CN restriction
  # Only certificates where CN matches this pattern can assume the role
  role_name                 = "${var.name_prefix}-restricted-role"
  role_inline_policy        = data.aws_iam_policy_document.role_policy.json
  role_max_session_duration = 3600
  role_subject_cn_condition = var.allowed_subject_cn

  # Profile with scoped session policy
  profile_name             = "restricted"
  profile_session_policy   = data.aws_iam_policy_document.session_policy.json
  profile_session_duration = 1800
  profile_enabled          = true

  tags = {
    Environment = var.environment
    Example     = "advanced"
    CostCenter  = "security"
  }
}

# ── Variables ─────────────────────────────────────────────────────────────────

variable "aws_region" {
  type    = string
  default = "eu-west-1"
}

variable "name_prefix" {
  type    = string
  default = "prod"
}

variable "environment" {
  type    = string
  default = "production"
}

variable "acm_pca_arn" {
  description = "ARN of the existing ACM Private CA."
  type        = string
}

variable "s3_bucket_name" {
  description = "S3 bucket name the session policy restricts access to."
  type        = string
}

variable "allowed_subject_cn" {
  description = "Subject CN pattern allowed to assume the role. Supports wildcards (e.g. '*.prod.internal')."
  type        = string
  default     = "*.prod.internal"
}

# ── Outputs ───────────────────────────────────────────────────────────────────

output "trust_anchor_arn" {
  value = module.iam_roles_anywhere.trust_anchor_arn
}

output "profile_arn" {
  value = module.iam_roles_anywhere.profile_arn
}

output "role_arn" {
  value = module.iam_roles_anywhere.role_arn
}

output "signing_helper_cmd" {
  value = module.iam_roles_anywhere.aws_signing_helper_command
}
