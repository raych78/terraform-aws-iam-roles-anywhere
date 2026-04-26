variable "name_prefix" {
  type = string
}

variable "role_name" {
  type = string
}

variable "trust_anchor_arn" {
  type = string
}

variable "managed_policy_arns" {
  type    = list(string)
  default = []
}

variable "inline_policy" {
  type    = string
  default = null
}

variable "max_session_duration" {
  type    = number
  default = 3600
}

variable "subject_cn_condition" {
  description = "If set, restrict assumption to certificates matching this Subject CN (supports wildcards)."
  type        = string
  default     = null
}

variable "tags" {
  type    = map(string)
  default = {}
}
