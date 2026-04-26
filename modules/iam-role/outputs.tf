output "role_arn" {
  description = "ARN of the IAM role."
  value       = aws_iam_role.this.arn
}

output "role_name" {
  description = "Name of the IAM role."
  value       = aws_iam_role.this.name
}

output "role_id" {
  description = "ID of the IAM role."
  value       = aws_iam_role.this.id
}

output "trust_policy_json" {
  description = "The trust policy JSON document applied to the role."
  value       = data.aws_iam_policy_document.trust_policy.json
}
