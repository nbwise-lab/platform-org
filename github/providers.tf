provider "aws" {
  region = "us-east-1"

  # Refuses to run against any other account, whatever AWS_PROFILE says.
  allowed_account_ids = [local.management_account_id]
}

# Ephemeral: the App key is never written to the plan file or to state.
ephemeral "aws_secretsmanager_secret_version" "github_app_key" {
  secret_id = local.github_app[var.github_app_role].private_key_secret_arn
}

provider "github" {
  owner = local.github_org

  app_auth {
    id              = local.github_app[var.github_app_role].app_id
    installation_id = local.github_app[var.github_app_role].installation_id
    # Despite the name, pem_file takes the PEM *contents*, not a path.
    pem_file = ephemeral.aws_secretsmanager_secret_version.github_app_key.secret_string
  }
}
