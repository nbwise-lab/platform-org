# Org singletons that already exist with GitHub defaults, so they are imported.
import {
  to = github_actions_organization_permissions.this
  id = "nbwise-lab"
}

import {
  to = github_actions_organization_workflow_permissions.this
  id = "nbwise-lab"
}

resource "github_actions_organization_permissions" "this" {
  enabled_repositories = "all"
  allowed_actions      = "selected"
  sha_pinning_required = true # applies to actions; reusable workflows may still use tags

  allowed_actions_config {
    github_owned_allowed = true
    verified_allowed     = false
    patterns_allowed = [
      "aws-actions/configure-aws-credentials@*",
      "hashicorp/setup-terraform@*",
    ]
  }
}

resource "github_actions_organization_workflow_permissions" "this" {
  organization_slug                = local.github_org
  default_workflow_permissions     = "read"
  can_approve_pull_request_reviews = false
}

# Numeric owner and repo IDs are never reused, unlike names, so AWS trust policies can pin them.
resource "github_actions_organization_oidc_subject_claim_customization_template" "this" {
  include_claim_keys = ["repo", "context", "job_workflow_ref", "repository_owner_id", "repository_id"]
}

# Fork PR workflow approval is set by hand: the provider has no resource for it yet.
