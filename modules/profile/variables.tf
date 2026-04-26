variable "name_prefix" {
  type = string
}

variable "profile_name" {
  type = string
}

variable "trust_anchor_arn" {
  type = string
}

variable "role_arns" {
  type = list(string)
}

variable "session_policy" {
  type    = string
  default = null
}

variable "session_duration" {
  type    = number
  default = 3600
}

variable "enabled" {
  type    = bool
  default = true
}

variable "tags" {
  type    = map(string)
  default = {}
}
