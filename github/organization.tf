# The org was created by hand, so it is imported: the first plan shows current -> desired.
import {
  to = github_organization_settings.this
  id = local.github_org_id
}

# Every attribute is set explicitly: the provider defaults are permissive.
resource "github_organization_settings" "this" {
  billing_email = var.billing_email

  default_repository_permission = "none"

  members_can_create_repositories         = false
  members_can_create_public_repositories  = false
  members_can_create_private_repositories = false
  members_can_fork_private_repositories   = false

  members_can_create_pages         = false
  members_can_create_public_pages  = false
  members_can_create_private_pages = false
  has_organization_projects        = false
  has_repository_projects          = false

  # DCO sign-off, not commit signing (that is required_signatures in rulesets.tf).
  web_commit_signoff_required = false

  # The *_enabled_for_new_repositories flags are not set: GitHub retired them, so the
  # provider still accepts them but they change nothing.

  lifecycle {
    prevent_destroy = true
  }
}
