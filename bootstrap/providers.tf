provider "aws" {
  region = "us-east-1"

  # Refuses to run against any other account, whatever AWS_PROFILE says.
  allowed_account_ids = [local.management_account_id]

  # No profile: AWS_PROFILE locally, OIDC role credentials in CI.

  default_tags {
    tags = {
      ManagedBy  = "terraform"
      Owner      = "nbwise"
      Repository = "nbwise-lab/platform-org"
      Stack      = "platform-org/bootstrap"
      Lifecycle  = "baseline"
    }
  }
}
