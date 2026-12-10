# Slot for the GitHub App private key. Terraform creates only the container; the value
# is put once with the AWS CLI, so the key never appears in code, plans or state.
# Separate KMS key: being able to decrypt state must not mean decrypting the App key.

data "aws_iam_policy_document" "secrets_key" {
  statement {
    sid       = "EnableIamPolicies"
    effect    = "Allow"
    actions   = ["kms:*"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:${local.partition}:iam::${local.account_id}:root"]
    }
  }
}

resource "aws_kms_key" "platform_secrets" {
  description             = "Platform secrets (GitHub App keys) — management account"
  key_usage               = "ENCRYPT_DECRYPT"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  policy                  = data.aws_iam_policy_document.secrets_key.json

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_kms_alias" "platform_secrets" {
  name          = "alias/${local.name_prefix}-platform-secrets"
  target_key_id = aws_kms_key.platform_secrets.key_id
}

resource "aws_secretsmanager_secret" "github_app_private_key" {
  name                    = "${local.name_prefix}/platform/github-app/${local.github_app_slug}/private-key"
  description             = "Private key of the org-owned GitHub App ${local.github_app_slug} (nbwise-lab). Value set out-of-band with the AWS CLI."
  kms_key_id              = aws_kms_key.platform_secrets.arn
  recovery_window_in_days = 30

  lifecycle {
    prevent_destroy = true
  }
}
