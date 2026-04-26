module "trust_anchor" {
  source = "./modules/trust-anchor"

  name_prefix  = var.name_prefix
  source_type  = var.trust_anchor_source_type
  ca_pem       = var.trust_anchor_ca_pem
  acm_pca_arn  = var.trust_anchor_acm_pca_arn
  enabled      = var.trust_anchor_enabled
  tags         = var.tags
}

module "iam_role" {
  source = "./modules/iam-role"

  name_prefix           = var.name_prefix
  role_name             = var.role_name
  trust_anchor_arn      = module.trust_anchor.trust_anchor_arn
  managed_policy_arns   = var.role_managed_policy_arns
  inline_policy         = var.role_inline_policy
  max_session_duration  = var.role_max_session_duration
  subject_cn_condition  = var.role_subject_cn_condition
  tags                  = var.tags
}

module "profile" {
  source = "./modules/profile"

  name_prefix      = var.name_prefix
  profile_name     = var.profile_name
  trust_anchor_arn = module.trust_anchor.trust_anchor_arn
  role_arns        = [module.iam_role.role_arn]
  session_policy   = var.profile_session_policy
  session_duration = var.profile_session_duration
  enabled          = var.profile_enabled
  tags             = var.tags
}
