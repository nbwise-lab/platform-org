# GitHub Actions signs in to this account with short-lived OIDC tokens: no stored keys.
# A token is accepted only from platform-org, in the expected context, running a
# platform-ci workflow at a v1 release tag (tags there are immutable, owner-created).

locals {
  github_oidc_host = "token.actions.githubusercontent.com"
  github_org       = "nbwise-lab"

  # Numeric IDs are never reused, unlike names.
  github_org_id        = "360472983"
  platform_org_repo_id = "1478653375"

  # Git tag names can't contain ':', so the wildcard can't reach past the tag.
  platform_ci_tag = "v1.*"

  github_sub_prefix = "repo:${local.github_org}@${local.github_org_id}/platform-org@${local.platform_org_repo_id}"
  github_sub_suffix = "repository_owner_id:${local.github_org_id}:repository_id:${local.platform_org_repo_id}"

  # Role name suffix => accepted subjects. Plans: PRs and the post-merge plan.
  # Applies: only after approval in the management environment.
  github_subjects = {
    plan = [
      for context in ["pull_request", "environment:management-plan"] :
      "${local.github_sub_prefix}:${context}:job_workflow_ref:${local.github_org}/platform-ci/.github/workflows/terraform-plan.yml@refs/tags/${local.platform_ci_tag}:${local.github_sub_suffix}"
    ]
    apply = [
      "${local.github_sub_prefix}:environment:management:job_workflow_ref:${local.github_org}/platform-ci/.github/workflows/terraform-apply.yml@refs/tags/${local.platform_ci_tag}:${local.github_sub_suffix}"
    ]
  }
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://${local.github_oidc_host}"
  client_id_list = ["sts.amazonaws.com"]
  # No thumbprint_list: AWS validates GitHub's certificate against its own trusted CAs.
}

data "aws_iam_policy_document" "github_trust" {
  for_each = local.github_subjects

  statement {
    sid     = "GitHubActionsOidc"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "${local.github_oidc_host}:sub"
      values   = each.value
    }

    # The GitHub tag ruleset (v*) doesn't cover tags with a slash, but "*" above would match them.
    condition {
      test     = "StringNotLike"
      variable = "${local.github_oidc_host}:sub"
      values   = ["*@refs/tags/*/*"]
    }
  }
}

resource "aws_iam_role" "github" {
  for_each = local.github_subjects

  name                 = "gha-tf-${each.key}"
  description          = "GitHub Actions ${each.key} role for nbwise-lab/platform-org (OIDC, via platform-ci)"
  assume_role_policy   = data.aws_iam_policy_document.github_trust[each.key].json
  max_session_duration = 3600
}

# --- Plan role: read everything, write only lock files, read only the plan App key ---

data "aws_iam_policy_document" "plan" {
  statement {
    sid       = "StateLockFiles"
    effect    = "Allow"
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/*.tflock"]
  }

  statement {
    sid       = "StateKey"
    effect    = "Allow"
    actions   = ["kms:Decrypt", "kms:GenerateDataKey"]
    resources = [aws_kms_key.state.arn]
  }

  statement {
    sid       = "PlanAppKey"
    effect    = "Allow"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = [aws_secretsmanager_secret.github_app_private_key["plan"].arn]
  }

  # The secrets key may be used only by Secrets Manager, and only for the plan App's secret.
  statement {
    sid       = "PlanAppKeyDecrypt"
    effect    = "Allow"
    actions   = ["kms:Decrypt"]
    resources = [aws_kms_key.platform_secrets.arn]

    condition {
      test     = "StringEquals"
      variable = "kms:ViaService"
      values   = ["secretsmanager.${local.region}.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "kms:EncryptionContext:SecretARN"
      values   = [aws_secretsmanager_secret.github_app_private_key["plan"].arn]
    }
  }
}

resource "aws_iam_role_policy" "plan" {
  name   = "terraform-plan"
  role   = aws_iam_role.github["plan"].name
  policy = data.aws_iam_policy_document.plan.json
}

# --- Apply role: admin, minus what no pipeline run should ever do ---

data "aws_iam_policy_document" "apply_guardrails" {
  statement {
    sid    = "ProtectStateBucket"
    effect = "Deny"
    actions = [
      "s3:BypassGovernanceRetention",
      "s3:PutBucketObjectLockConfiguration",
      "s3:DeleteBucket",
    ]
    resources = [aws_s3_bucket.state.arn, "${aws_s3_bucket.state.arn}/*"]
  }

  # Terraform overwrites state but never deletes it; only the .tflock files are deleted.
  statement {
    sid       = "ProtectStateObjects"
    effect    = "Deny"
    actions   = ["s3:DeleteObject", "s3:DeleteObjectVersion"]
    resources = ["${aws_s3_bucket.state.arn}/*.tfstate"]
  }

  statement {
    sid       = "ProtectKeys"
    effect    = "Deny"
    actions   = ["kms:ScheduleKeyDeletion", "kms:DisableKey"]
    resources = [aws_kms_key.state.arn, aws_kms_key.platform_secrets.arn]
  }

  statement {
    sid       = "ProtectOrganization"
    effect    = "Deny"
    actions   = ["organizations:DeleteOrganization", "organizations:LeaveOrganization"]
    resources = ["*"]
  }

  statement {
    sid    = "ProtectAuditTrail"
    effect = "Deny"
    actions = [
      "cloudtrail:StopLogging",
      "cloudtrail:DeleteTrail",
      "cloudtrail:UpdateTrail",
      "cloudtrail:PutEventSelectors",
    ]
    resources = ["*"]
  }

  statement {
    sid       = "NoLongLivedCredentials"
    effect    = "Deny"
    actions   = ["iam:CreateUser", "iam:CreateAccessKey", "iam:CreateLoginProfile"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "apply_guardrails" {
  name   = "pipeline-guardrails"
  role   = aws_iam_role.github["apply"].name
  policy = data.aws_iam_policy_document.apply_guardrails.json
}

# --- Managed policies, and exclusive ownership of each role's permissions ---

locals {
  github_role_managed_policies = {
    plan  = "arn:${local.partition}:iam::aws:policy/ReadOnlyAccess"
    apply = "arn:${local.partition}:iam::aws:policy/AdministratorAccess"
  }
}

resource "aws_iam_role_policy_attachment" "github" {
  for_each = local.github_role_managed_policies

  role       = aws_iam_role.github[each.key].name
  policy_arn = each.value
}

# A policy attached or written by hand shows up in the next plan and is removed by the apply.
resource "aws_iam_role_policy_attachments_exclusive" "github" {
  for_each = local.github_role_managed_policies

  role_name   = aws_iam_role.github[each.key].name
  policy_arns = [aws_iam_role_policy_attachment.github[each.key].policy_arn]
}

resource "aws_iam_role_policies_exclusive" "github" {
  for_each = {
    plan  = aws_iam_role_policy.plan.name
    apply = aws_iam_role_policy.apply_guardrails.name
  }

  role_name    = aws_iam_role.github[each.key].name
  policy_names = [each.value]
}
