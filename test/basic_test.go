package test

import (
	"os"
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// TestBasicExample validates the basic example plan and (optionally) apply.
//
// LocalStack note: aws_rolesanywhere_* resources require LocalStack Pro.
// Set LOCALSTACK_PRO=true and LOCALSTACK_AUTH_TOKEN to run apply tests.
// Without Pro, only terraform plan is validated (PlanOnly mode).
func TestBasicExample(t *testing.T) {
	t.Parallel()

	localstackPro := os.Getenv("LOCALSTACK_PRO") == "true"

	// Point provider to LocalStack endpoint when running locally
	envVars := map[string]string{}
	if os.Getenv("LOCALSTACK_ENDPOINT") != "" {
		envVars["AWS_ENDPOINT_URL"] = os.Getenv("LOCALSTACK_ENDPOINT")
		envVars["AWS_ACCESS_KEY_ID"] = "test"
		envVars["AWS_SECRET_ACCESS_KEY"] = "test"
		envVars["AWS_DEFAULT_REGION"] = "eu-west-1"
	}

	terraformOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../examples/basic",
		EnvVars:      envVars,
		Vars: map[string]interface{}{
			"aws_region": "eu-west-1",
		},
		// Always run plan; only apply when LocalStack Pro is available
		PlanFilePath: "/tmp/basic.tfplan",
	})

	// Always validate the plan
	t.Run("Plan", func(t *testing.T) {
		planOutput := terraform.InitAndPlan(t, terraformOptions)
		assert.Contains(t, planOutput, "aws_rolesanywhere_trust_anchor")
		assert.Contains(t, planOutput, "aws_rolesanywhere_profile")
		assert.Contains(t, planOutput, "aws_iam_role")
	})

	if !localstackPro {
		t.Log("Skipping Apply: LOCALSTACK_PRO not set. Set LOCALSTACK_PRO=true with a valid LOCALSTACK_AUTH_TOKEN to run full apply tests.")
		return
	}

	// Apply + validate outputs + destroy
	defer terraform.Destroy(t, terraformOptions)
	terraform.InitAndApply(t, terraformOptions)

	t.Run("Outputs", func(t *testing.T) {
		trustAnchorARN := terraform.Output(t, terraformOptions, "trust_anchor_arn")
		require.NotEmpty(t, trustAnchorARN, "trust_anchor_arn should not be empty")
		assert.Contains(t, trustAnchorARN, "arn:aws:rolesanywhere:")

		roleARN := terraform.Output(t, terraformOptions, "role_arn")
		require.NotEmpty(t, roleARN, "role_arn should not be empty")
		assert.Contains(t, roleARN, "arn:aws:iam::")

		profileARN := terraform.Output(t, terraformOptions, "profile_arn")
		require.NotEmpty(t, profileARN, "profile_arn should not be empty")
		assert.Contains(t, profileARN, "arn:aws:rolesanywhere:")

		signingCmd := terraform.Output(t, terraformOptions, "aws_signing_helper_command")
		require.NotEmpty(t, signingCmd)
		assert.Contains(t, signingCmd, "--trust-anchor-arn")
		assert.Contains(t, signingCmd, "--profile-arn")
		assert.Contains(t, signingCmd, "--role-arn")
	})
}
