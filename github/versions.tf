terraform {
  # Exact binary pinned in ../.terraform-version (tenv).
  required_version = "~> 1.17.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.53"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.13"
    }
  }
}
