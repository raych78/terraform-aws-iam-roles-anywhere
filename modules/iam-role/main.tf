data "aws_iam_policy_document" "trust_policy" {
  statement {
    sid     = "RolesAnywhereAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole", "sts:TagSession", "sts:SetSourceIdentity"]

    principals {
      type        = "Service"
      identifiers = ["rolesanywhere.amazonaws.com"]
    }

    # Restrict to the specific trust anchor created by this module
    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [var.trust_anchor_arn]
    }

    # Optional: restrict to certificates with a specific Subject CN
    dynamic "condition" {
      for_each = var.subject_cn_condition != null ? [1] : []
      content {
        test     = "StringLike"
        variable = "rolesanywhere:X509Subject/CN"
        values   = [var.subject_cn_condition]
      }
    }
  }
}

resource "aws_iam_role" "this" {
  name                 = var.role_name
  assume_role_policy   = data.aws_iam_policy_document.trust_policy.json
  max_session_duration = var.max_session_duration

  tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "terraform-aws-iam-roles-anywhere"
  })
}

resource "aws_iam_role_policy_attachment" "managed" {
  for_each = toset(var.managed_policy_arns)

  role       = aws_iam_role.this.name
  policy_arn = each.value
}

resource "aws_iam_role_policy" "inline" {
  count = var.inline_policy != null ? 1 : 0

  name   = "${var.role_name}-inline"
  role   = aws_iam_role.this.id
  policy = var.inline_policy
}
