#!/usr/bin/env bash
# setup-github.sh
# Run this once locally to push the module to your GitHub account.
# Prerequisites: git, gh (GitHub CLI) installed and authenticated.
#
# Usage:
#   chmod +x setup-github.sh
#   GITHUB_USERNAME=your-username ./setup-github.sh

set -euo pipefail

REPO_NAME="terraform-aws-iam-roles-anywhere"
GITHUB_USERNAME="${GITHUB_USERNAME:-}"

if [[ -z "$GITHUB_USERNAME" ]]; then
  echo "ERROR: Set GITHUB_USERNAME before running."
  echo "Usage: GITHUB_USERNAME=your-username ./setup-github.sh"
  exit 1
fi

echo "==> Initializing git repo..."
git init
git add .
git commit -m "feat: initial module — IAM Roles Anywhere + PKI trust anchor"

echo "==> Creating public GitHub repo via gh CLI..."
gh repo create "${GITHUB_USERNAME}/${REPO_NAME}" \
  --public \
  --description "Terraform module: AWS IAM Roles Anywhere with X.509 trust anchor. Eliminates long-lived access keys for external workloads." \
  --push \
  --source=.

echo ""
echo "✅ Done! Your module is live at:"
echo "   https://github.com/${GITHUB_USERNAME}/${REPO_NAME}"
echo ""
echo "Next steps:"
echo "  1. Replace 'your-github-username' in test/go.mod with: ${GITHUB_USERNAME}"
echo "  2. Add a GitHub Actions secret AWS_* if you want real apply tests"
echo "  3. Tag a release: git tag v1.0.0 && git push origin v1.0.0"
echo "  4. Add the repo to your portfolio / LinkedIn with the architecture diagram"
