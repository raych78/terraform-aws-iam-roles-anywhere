output "profile_arn" {
  description = "ARN of the Roles Anywhere profile."
  value       = aws_rolesanywhere_profile.this.arn
}

output "profile_id" {
  description = "ID of the Roles Anywhere profile."
  value       = aws_rolesanywhere_profile.this.id
}
