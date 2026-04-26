resource "aws_rolesanywhere_profile" "this" {
  name                     = "${var.name_prefix}-${var.profile_name}"
  enabled                  = var.enabled
  role_arns                = var.role_arns
  session_policy           = var.session_policy
  duration_seconds         = var.session_duration

  tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "terraform-aws-iam-roles-anywhere"
  })
}
