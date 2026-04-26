# terraform-aws-iam-roles-anywhere

> **Eliminate long-lived AWS access keys for workloads running outside AWS.**

This Terraform module provisions [AWS IAM Roles Anywhere](https://docs.aws.amazon.com/rolesanywhere/latest/userguide/introduction.html) — a service that lets on-premises servers, CI/CD agents, Kubernetes clusters, or any external workload authenticate to AWS using X.509 certificates and assume IAM roles, without storing a single static access key.

Used and battle-tested in a production fintech environment (regulated under French banking law).

---

## Why this matters

| Before | After |
|---|---|
| Long-lived `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` stored in vaults or env vars | Short-lived STS credentials (≤ 1h), auto-rotated |
| Credential sprawl across 30+ servers | Centralised PKI trust, one trust anchor |
| Manual key rotation | Rotation handled by your existing CA lifecycle |
| No per-workload identity | Subject CN / SAN conditions restrict which cert can assume which role |

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│  External workload (on-prem / CI / K8s node)                    │
│                                                                 │
│  aws_signing_helper credential-process                          │
│    --certificate client.crt   ← issued by your CA              │
│    --private-key  client.key                                    │
│    --trust-anchor-arn  <arn>                                    │
│    --profile-arn       <arn>                                    │
│    --role-arn          <arn>                                    │
└───────────────────┬─────────────────────────────────────────────┘
                    │  HTTPS  (X.509 mutual auth)
                    ▼
┌─────────────────────────────────────────────────────────────────┐
│  AWS IAM Roles Anywhere                                         │
│                                                                 │
│  1. Validates certificate chain against Trust Anchor (CA cert)  │
│  2. Checks Profile → role is in allowed list                    │
│  3. Checks IAM Role trust policy (SourceArn + Subject CN)       │
│  4. Calls STS AssumeRole → returns temp credentials (≤ 1h)     │
└─────────────────────────────────────────────────────────────────┘
                    │
                    ▼
         AWS STS temporary credentials
         (AccessKeyId, SecretAccessKey, SessionToken)
```

**Three resources, three responsibilities:**

- **Trust Anchor** — registers your CA (self-signed PEM or ACM Private CA). Roles Anywhere validates any client cert against this CA.
- **IAM Role** — standard IAM role with a trust policy scoped to `rolesanywhere.amazonaws.com` + optional Subject CN condition.
- **Profile** — links the trust anchor to one or more roles, with an optional session policy for fine-grained permission scoping.

---

## Usage

### Basic (self-signed CA, dev/test)

```hcl
resource "tls_private_key" "ca" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "tls_self_signed_cert" "ca" {
  private_key_pem   = tls_private_key.ca.private_key_pem
  is_ca_certificate = true
  subject { common_name = "dev-ca.example.com" }
  validity_period_hours = 8760
  allowed_uses = ["cert_signing", "crl_signing"]
}

module "iam_roles_anywhere" {
  source = "github.com/your-github-username/terraform-aws-iam-roles-anywhere"

  name_prefix              = "dev"
  trust_anchor_source_type = "CERTIFICATE_BUNDLE"
  trust_anchor_ca_pem      = tls_self_signed_cert.ca.cert_pem

  role_name          = "dev-roles-anywhere-role"
  role_inline_policy = data.aws_iam_policy_document.my_policy.json

  profile_name = "default"
}
```

### Production (ACM Private CA + Subject CN restriction)

```hcl
module "iam_roles_anywhere" {
  source = "github.com/your-github-username/terraform-aws-iam-roles-anywhere"

  name_prefix              = "prod"
  trust_anchor_source_type = "AWS_ACM_PCA"
  trust_anchor_acm_pca_arn = "arn:aws:acm-pca:eu-west-1:123456789012:certificate-authority/..."

  role_name                 = "prod-ci-role"
  role_managed_policy_arns  = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
  role_subject_cn_condition = "*.prod.internal"   # Only certs with this CN pattern

  profile_name             = "ci"
  profile_session_policy   = data.aws_iam_policy_document.scoped.json
  profile_session_duration = 1800

  tags = { Environment = "production" }
}
```

### Retrieve credentials (on the workload)

```bash
# Install aws_signing_helper
# https://docs.aws.amazon.com/rolesanywhere/latest/userguide/helper-sign.html

aws_signing_helper credential-process \
  --certificate /etc/ssl/client.crt \
  --private-key /etc/ssl/client.key \
  --trust-anchor-arn <trust_anchor_arn output> \
  --profile-arn     <profile_arn output> \
  --role-arn        <role_arn output>
```

Or use it as a `credential_process` in `~/.aws/config`:

```ini
[profile my-workload]
credential_process = aws_signing_helper credential-process \
  --certificate /etc/ssl/client.crt \
  --private-key /etc/ssl/client.key \
  --trust-anchor-arn arn:aws:rolesanywhere:... \
  --profile-arn      arn:aws:rolesanywhere:... \
  --role-arn         arn:aws:iam::...
```

---

## Module structure

```
terraform-aws-iam-roles-anywhere/
├── modules/
│   ├── trust-anchor/     # aws_rolesanywhere_trust_anchor
│   ├── iam-role/         # aws_iam_role with Roles Anywhere trust policy
│   └── profile/          # aws_rolesanywhere_profile
├── examples/
│   ├── basic/            # Self-signed CA, minimal setup
│   └── advanced/         # ACM PCA, session policy, CN restriction
└── test/
    └── basic_test.go     # Terratest (plan + optional apply via LocalStack Pro)
```

---

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `name_prefix` | Prefix for all resource names | `string` | — | ✅ |
| `trust_anchor_source_type` | `CERTIFICATE_BUNDLE` or `AWS_ACM_PCA` | `string` | `CERTIFICATE_BUNDLE` | — |
| `trust_anchor_ca_pem` | PEM CA certificate (sensitive) | `string` | `null` | When BUNDLE |
| `trust_anchor_acm_pca_arn` | ACM Private CA ARN | `string` | `null` | When PCA |
| `trust_anchor_enabled` | Enable/disable trust anchor | `bool` | `true` | — |
| `role_name` | IAM role name | `string` | — | ✅ |
| `role_managed_policy_arns` | Managed policies to attach | `list(string)` | `[]` | — |
| `role_inline_policy` | Inline policy JSON | `string` | `null` | — |
| `role_max_session_duration` | Max session duration (s) | `number` | `3600` | — |
| `role_subject_cn_condition` | Restrict to Subject CN pattern | `string` | `null` | — |
| `profile_name` | Roles Anywhere profile name | `string` | — | ✅ |
| `profile_session_policy` | Session policy JSON | `string` | `null` | — |
| `profile_session_duration` | Session duration (s) | `number` | `3600` | — |
| `profile_enabled` | Enable/disable profile | `bool` | `true` | — |
| `tags` | Tags applied to all resources | `map(string)` | `{}` | — |

## Outputs

| Name | Description |
|---|---|
| `trust_anchor_arn` | ARN of the trust anchor |
| `trust_anchor_id` | ID of the trust anchor |
| `role_arn` | ARN of the IAM role |
| `role_name` | Name of the IAM role |
| `profile_arn` | ARN of the Roles Anywhere profile |
| `profile_id` | ID of the Roles Anywhere profile |
| `aws_signing_helper_command` | Ready-to-use signing helper command |

---

## Security considerations

- **Never commit CA private keys** — `.gitignore` excludes `*.pem`, `*.key`, `*.crt`.
- **Use ACM Private CA in production** — self-signed CAs have no CRL/OCSP; a compromised cert cannot be revoked.
- **Scope with Subject CN conditions** — `role_subject_cn_condition` adds an IAM condition so only certificates with a matching CN can assume the role, even if they are validly signed by the CA.
- **Use session policies on profiles** — `profile_session_policy` further scopes permissions below what the role allows (principle of least privilege).
- **Session duration** — default 3600s. Reduce to 900s for high-sensitivity workloads.

---

## Testing

Tests use [Terratest](https://terratest.gruntwork.io/).

```bash
cd test
go mod download

# Plan-only (no AWS credentials needed)
go test -v -timeout 10m -run TestBasicExample

# Full apply (requires LocalStack Pro)
LOCALSTACK_PRO=true \
LOCALSTACK_AUTH_TOKEN=<token> \
LOCALSTACK_ENDPOINT=http://localhost:4566 \
go test -v -timeout 30m -run TestBasicExample
```

> **LocalStack note:** `aws_rolesanywhere_*` resources require [LocalStack Pro](https://localstack.cloud/). The test automatically skips the apply phase without `LOCALSTACK_PRO=true`.

---

## CI

GitHub Actions runs on every push and PR:
- `terraform fmt -check -recursive`
- `terraform validate` (root + all examples)
- TFLint
- Terratest in plan-only mode (no real AWS credentials required)

---

## Requirements

| Name | Version |
|---|---|
| terraform | >= 1.5.0 |
| aws provider | >= 5.0.0 |
| tls provider | >= 4.0.0 |

---

## License

MIT
