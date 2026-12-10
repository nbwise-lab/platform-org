resource "github_repository" "platform" {
  for_each = local.platform_repositories

  name        = each.key
  description = each.value.description
  topics      = each.value.topics
  visibility  = "public"

  # Created empty; the default branch comes from the first push.
  auto_init = false

  has_issues      = true # Renovate's Dependency Dashboard needs Issues
  has_projects    = false
  has_wiki        = false
  has_discussions = false

  # Squash only: GitHub signs squash commits (required_signatures).
  allow_merge_commit          = false
  allow_rebase_merge          = false
  allow_squash_merge          = true
  squash_merge_commit_title   = "PR_TITLE"
  squash_merge_commit_message = "PR_BODY"
  allow_auto_merge            = false
  allow_update_branch         = true
  delete_branch_on_merge      = true

  security_and_analysis {
    secret_scanning {
      status = "enabled"
    }
    secret_scanning_push_protection {
      status = "enabled"
    }
    # advanced_security: always on for public repos; setting it errors.
  }

  archive_on_destroy = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "github_repository_vulnerability_alerts" "platform" {
  for_each = github_repository.platform

  repository = each.value.name
  enabled    = true
}

# Off on purpose: Renovate is the only update bot; declared so a UI toggle shows as drift.
resource "github_repository_dependabot_security_updates" "platform" {
  for_each = github_repository.platform

  repository = each.value.name
  enabled    = false

  depends_on = [github_repository_vulnerability_alerts.platform]
}
