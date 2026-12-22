data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
data "aws_partition" "current" {}

locals {
  # Hard-coded so allowed_account_ids means something; account IDs are not secrets.
  management_account_id = "897993777202"

  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.region
  partition  = data.aws_partition.current.partition

  name_prefix = "nbwise"

  # Globally unique, predictable, and tells you where it lives.
  state_bucket_name = "${local.name_prefix}-tfstate-${local.account_id}-${local.region}"

  # Built from the name, not read from the bucket: policies that use it stay readable in
  # the plan even when the bucket itself has a pending change (a tag, for example).
  state_bucket_arn = "arn:${local.partition}:s3:::${local.state_bucket_name}"

  # Owner's SSO admin role; the suffix changes if Identity Center recreates it.
  sso_admin_role_arn = "arn:${local.partition}:iam::${local.account_id}:role/aws-reserved/sso.amazonaws.com/AWSReservedSSO_AdministratorAccess_*"

  # Write App for applies, read-only App for plans: a plan runs code from the PR.
  github_app_slugs = {
    apply = "nbwise-terraform"
    plan  = "nbwise-terraform-plan"
  }
}
