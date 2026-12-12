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

# Ephemeral: not stored in the saved plan, so a plan made with the read-only App can be
# applied with the write App. No default: the write App is always a deliberate choice.
# Plan with the read-only App using -refresh=false: GitHub hides merge settings and ruleset
# bypass actors from it, so a refresh shows false changes.
variable "github_app_role" {
  description = "GitHub App to authenticate as: \"plan\" (read-only) or \"apply\" (write). Set TF_VAR_github_app_role for each command."
  type        = string
  ephemeral   = true
  nullable    = false

  validation {
    condition     = contains(["plan", "apply"], var.github_app_role)
    error_message = "github_app_role must be \"plan\" or \"apply\"."
  }
}
