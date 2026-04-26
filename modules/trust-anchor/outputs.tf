output "trust_anchor_arn" {
  description = "ARN of the trust anchor."
  value       = aws_rolesanywhere_trust_anchor.this.arn
}

output "trust_anchor_id" {
  description = "ID of the trust anchor."
  value       = aws_rolesanywhere_trust_anchor.this.id
}
