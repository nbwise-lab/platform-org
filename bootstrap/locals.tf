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

  github_app_slug = "nbwise-terraform"
}
