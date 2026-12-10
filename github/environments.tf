# Required reviewers work on GitHub Free only because the repos are public.

resource "github_repository_environment" "this" {
  for_each = local.environments

  repository  = github_repository.platform[each.value.repository].name
  environment = each.value.name

  can_admins_bypass   = false
  prevent_self_review = local.review_policy.prevent_self_review

  dynamic "reviewers" {
    for_each = length(each.value.reviewer_teams) > 0 ? [1] : []
    content {
      teams = [for t in each.value.reviewer_teams : github_team.this[t].id]
    }
  }

  # Only `main` may deploy (explicit pattern, see main_only below).
  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }

  # Without this, GitHub silently drops a reviewer team that has no repo access yet.
  depends_on = [github_repository_collaborators.platform]
}

resource "github_repository_environment_deployment_policy" "main_only" {
  for_each = local.environments

  repository     = github_repository.platform[each.value.repository].name
  environment    = github_repository_environment.this[each.key].environment
  branch_pattern = "main"
}
