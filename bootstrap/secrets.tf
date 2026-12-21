# Slots for the GitHub App private keys. Terraform creates only the containers; the values
# are put once with the AWS CLI, so the keys never appear in code, plans or state.
# Separate KMS key: being able to decrypt state must not mean decrypting the App keys.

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

  # Second lock: even without the secret policies, each key decrypts only for its own role.
  dynamic "statement" {
    for_each = local.github_app_slugs

    content {
      sid       = "DenyDecryptExceptOwnRole${title(statement.key)}"
      effect    = "Deny"
      actions   = ["kms:Decrypt"]
      resources = ["*"]

      principals {
        type        = "AWS"
        identifiers = ["*"]
      }

      # A name pattern, not the secret's ARN: the secret already refers to this key (cycle).
      condition {
        test     = "StringLike"
        variable = "kms:EncryptionContext:SecretARN"
        values   = ["arn:${local.partition}:secretsmanager:${local.region}:${local.account_id}:secret:${local.name_prefix}/platform/github-app/${statement.value}/private-key-*"]
      }

      condition {
        test     = "ArnNotLike"
        variable = "aws:PrincipalArn"
        values   = [aws_iam_role.github[statement.key].arn, local.sso_admin_role_arn]
      }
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
  for_each = local.github_app_slugs

  name                    = "${local.name_prefix}/platform/github-app/${each.value}/private-key"
  description             = "Private key of the org-owned GitHub App ${each.value} (nbwise-lab). Value set out-of-band with the AWS CLI."
  kms_key_id              = aws_kms_key.platform_secrets.arn
  recovery_window_in_days = 30

  lifecycle {
    prevent_destroy = true
  }
}

# The first secret existed before for_each: rename it in state instead of recreating it.
moved {
  from = aws_secretsmanager_secret.github_app_private_key
  to   = aws_secretsmanager_secret.github_app_private_key["apply"]
}

# Each App key is readable only by its own pipeline role. The SSO admin role is a
# temporary exception: the github root still runs locally.
data "aws_iam_policy_document" "github_app_private_key" {
  for_each = local.github_app_slugs

  statement {
    sid       = "DenyReadExceptOwnRole"
    effect    = "Deny"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = ["*"] # in a secret policy: this secret only

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values = [
        aws_iam_role.github[each.key].arn,
        local.sso_admin_role_arn,
      ]
    }
  }
}

resource "aws_secretsmanager_secret_policy" "github_app_private_key" {
  for_each = local.github_app_slugs

  secret_arn          = aws_secretsmanager_secret.github_app_private_key[each.key].arn
  policy              = data.aws_iam_policy_document.github_app_private_key[each.key].json
  block_public_policy = true
}
