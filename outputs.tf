output "trust_anchor_arn" {
  description = "ARN of the IAM Roles Anywhere trust anchor."
  value       = module.trust_anchor.trust_anchor_arn
}

output "trust_anchor_id" {
  description = "ID of the IAM Roles Anywhere trust anchor."
  value       = module.trust_anchor.trust_anchor_id
}

output "role_arn" {
  description = "ARN of the IAM role assumed via Roles Anywhere."
  value       = module.iam_role.role_arn
}

output "role_name" {
  description = "Name of the IAM role."
  value       = module.iam_role.role_name
}

output "profile_arn" {
  description = "ARN of the Roles Anywhere profile."
  value       = module.profile.profile_arn
}

output "profile_id" {
  description = "ID of the Roles Anywhere profile."
  value       = module.profile.profile_id
}

output "aws_signing_helper_command" {
  description = "Example aws_signing_helper command to retrieve temporary credentials using this module's outputs."
  value       = <<-EOT
    aws_signing_helper credential-process \
      --certificate /path/to/client.crt \
      --private-key /path/to/client.key \
      --trust-anchor-arn ${module.trust_anchor.trust_anchor_arn} \
      --profile-arn ${module.profile.profile_arn} \
      --role-arn ${module.iam_role.role_arn}
  EOT
}
