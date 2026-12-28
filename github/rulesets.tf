# Repo-level rulesets: org-level rulesets need a paid plan.

resource "github_repository_ruleset" "default_branch" {
  for_each = github_repository.platform

  name        = "default-branch"
  repository  = each.value.name
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  # Break-glass for org owners, recorded in Rule Insights.
  bypass_actors {
    actor_type  = "OrganizationAdmin"
    bypass_mode = local.owner_bypass_mode
  }

  rules {
    deletion                = true
    non_fast_forward        = true
    required_linear_history = true
    required_signatures     = true

    pull_request {
      required_approving_review_count   = local.review_policy.required_approvals
      require_code_owner_review         = local.review_policy.require_code_owner_review
      require_last_push_approval        = local.review_policy.require_last_push_approval
      dismiss_stale_reviews_on_push     = true
      required_review_thread_resolution = true
      allowed_merge_methods             = ["squash"]
    }

    # Only where the checks exist: a check that never runs blocks every PR.
    dynamic "required_status_checks" {
      for_each = length(local.platform_repositories[each.key].required_checks) > 0 ? [1] : []
      content {
        strict_required_status_checks_policy = true # branch must be up to date with main

        dynamic "required_check" {
          for_each = local.platform_repositories[each.key].required_checks
          content {
            context        = required_check.value
            integration_id = 15368 # GitHub Actions: no other app can report these checks
          }
        }
      }
    }
  }
}

# Release tags: two rulesets, because a bypass actor bypasses every rule in its ruleset.

# Nobody can move or delete a release tag, with no bypass.
resource "github_repository_ruleset" "release_tags_immutable" {
  for_each = local.release_tag_repositories

  name        = "release-tags-immutable"
  repository  = github_repository.platform[each.key].name
  target      = "tag"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~ALL"] # not "refs/tags/v*": "*" stops at "/", so v1.0/x would be unprotected
      exclude = []
    }
  }

  rules {
    update           = true
    deletion         = true
    non_fast_forward = true
  }
}

# Only org owners can create release tags; write access is not enough.
resource "github_repository_ruleset" "release_tags_creation" {
  for_each = local.release_tag_repositories

  name        = "release-tags-creation"
  repository  = github_repository.platform[each.key].name
  target      = "tag"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~ALL"] # not "refs/tags/v*": "*" stops at "/", so v1.0/x would be unprotected
      exclude = []
    }
  }

  bypass_actors {
    actor_type  = "OrganizationAdmin"
    bypass_mode = "always" # tags are not created through PRs
  }

  rules {
    creation = true
  }
}
