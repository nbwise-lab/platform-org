# Kept out of the repo: TF_VAR_billing_email locally, a GitHub environment secret in CI.

variable "billing_email" {
  description = "Billing email of the GitHub organization (required by github_organization_settings)."
  type        = string
  sensitive   = true
  nullable    = false

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.billing_email))
    error_message = "billing_email must be an email address."
  }
}
