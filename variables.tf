variable "name_prefix" {
  description = "Prefix applied to all resource names."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{1,24}$", var.name_prefix))
    error_message = "name_prefix must be lowercase alphanumeric and hyphens, max 24 chars."
  }
}

variable "tags" {
  description = "Tags applied to all resources."
  type        = map(string)
  default     = {}
}

# ── Trust Anchor ──────────────────────────────────────────────────────────────

variable "trust_anchor_source_type" {
  description = "Source of the CA certificate: CERTIFICATE_BUNDLE (PEM string) or AWS_ACM_PCA (ACM Private CA ARN)."
  type        = string
  default     = "CERTIFICATE_BUNDLE"

  validation {
    condition     = contains(["CERTIFICATE_BUNDLE", "AWS_ACM_PCA"], var.trust_anchor_source_type)
    error_message = "trust_anchor_source_type must be CERTIFICATE_BUNDLE or AWS_ACM_PCA."
  }
}

variable "trust_anchor_ca_pem" {
  description = "PEM-encoded CA certificate. Required when trust_anchor_source_type is CERTIFICATE_BUNDLE."
  type        = string
  default     = null
  sensitive   = true
}

variable "trust_anchor_acm_pca_arn" {
  description = "ARN of the ACM Private CA. Required when trust_anchor_source_type is AWS_ACM_PCA."
  type        = string
  default     = null
}

variable "trust_anchor_enabled" {
  description = "Whether the trust anchor is enabled."
  type        = bool
  default     = true
}

# ── IAM Role ──────────────────────────────────────────────────────────────────

variable "role_name" {
  description = "Name of the IAM role assumed via Roles Anywhere."
  type        = string
}

variable "role_managed_policy_arns" {
  description = "List of managed IAM policy ARNs attached to the role."
  type        = list(string)
  default     = []
}

variable "role_inline_policy" {
  description = "JSON inline policy document attached to the role. Leave null for no inline policy."
  type        = string
  default     = null
}

variable "role_max_session_duration" {
  description = "Maximum session duration in seconds (900–3600)."
  type        = number
  default     = 3600

  validation {
    condition     = var.role_max_session_duration >= 900 && var.role_max_session_duration <= 3600
    error_message = "role_max_session_duration must be between 900 and 3600."
  }
}

variable "role_subject_cn_condition" {
  description = "If set, adds a condition restricting role assumption to certificates with this Subject CN. Supports wildcards via StringLike."
  type        = string
  default     = null
}

# ── Profile ───────────────────────────────────────────────────────────────────

variable "profile_name" {
  description = "Name of the Roles Anywhere profile."
  type        = string
}

variable "profile_session_policy" {
  description = "JSON session policy document scoping the profile's session permissions."
  type        = string
  default     = null
}

variable "profile_session_duration" {
  description = "Default session duration in seconds for this profile (900–3600)."
  type        = number
  default     = 3600

  validation {
    condition     = var.profile_session_duration >= 900 && var.profile_session_duration <= 3600
    error_message = "profile_session_duration must be between 900 and 3600."
  }
}

variable "profile_enabled" {
  description = "Whether the profile is enabled."
  type        = bool
  default     = true
}
