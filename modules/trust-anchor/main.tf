resource "aws_rolesanywhere_trust_anchor" "this" {
  name    = "${var.name_prefix}-trust-anchor"
  enabled = var.enabled

  source {
    source_type = var.source_type

    source_data {
      # CERTIFICATE_BUNDLE: inline PEM
      x509_certificate_data = var.source_type == "CERTIFICATE_BUNDLE" ? var.ca_pem : null
      # AWS_ACM_PCA: ACM Private CA ARN
      acm_pca_arn = var.source_type == "AWS_ACM_PCA" ? var.acm_pca_arn : null
    }
  }

  tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "terraform-aws-iam-roles-anywhere"
  })
}
