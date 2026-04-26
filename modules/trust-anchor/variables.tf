variable "name_prefix" {
  type = string
}

variable "source_type" {
  type = string
}

variable "ca_pem" {
  type      = string
  default   = null
  sensitive = true
}

variable "acm_pca_arn" {
  type    = string
  default = null
}

variable "enabled" {
  type    = bool
  default = true
}

variable "tags" {
  type    = map(string)
  default = {}
}
