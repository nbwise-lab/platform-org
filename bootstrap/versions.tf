terraform {
  # Exact binary pinned in ../.terraform-version (tenv); this guards against older/newer minors.
  required_version = "~> 1.17.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.53"
    }
  }
}
