# Authoritative: access added by hand in the UI is removed by the next apply.

resource "github_team" "this" {
  for_each = local.teams

  name        = each.key
  description = each.value.description
  privacy     = "closed" # visible to org members; needed for @mentions and CODEOWNERS
}

resource "github_team_members" "this" {
  for_each = local.populated_teams

  team_slug = github_team.this[each.key].slug

  dynamic "members" {
    for_each = each.value.members
    content {
      username = members.key
      role     = members.value
    }
  }

  lifecycle {
    precondition {
      condition     = alltrue([for h in local.humans : !startswith(h, "REPLACE-")])
      error_message = "Replace the placeholder login(s) in local.teams with real GitHub logins."
    }

    # With 0 required approvals, a second human could merge their own PR: require the targets first.
    precondition {
      condition = length(local.humans) <= 1 || (
        local.review_policy.required_approvals >= 1 &&
        local.review_policy.require_code_owner_review &&
        local.review_policy.require_last_push_approval &&
        local.review_policy.prevent_self_review
      )
      error_message = "A second human needs review_policy at its target values (required_approvals >= 1, code owner review, last-push approval, prevent self-review) in the same change."
    }
  }
}

# Empty teams are checked instead (an empty github_team_members isn't documented):
# the plan fails if anyone was added by hand.
data "github_team" "empty" {
  for_each = local.empty_teams

  slug = github_team.this[each.key].slug

  lifecycle {
    postcondition {
      condition     = length(self.members) == 0
      error_message = "Team ${each.key} has members that are not in code: ${join(", ", self.members)}. Remove them in GitHub, or declare them in local.teams through a PR."
    }
  }
}

# Only teams get repo access, never individual users.
# Org owners always have admin; GitHub doesn't list them as collaborators.
resource "github_repository_collaborators" "platform" {
  for_each = local.platform_repositories

  repository = github_repository.platform[each.key].name

  dynamic "team" {
    for_each = each.value.team_access
    content {
      team_id    = github_team.this[team.key].slug
      permission = team.value # pull | triage | push | maintain — never admin
    }
  }

  lifecycle {
    precondition {
      condition     = alltrue([for p in values(each.value.team_access) : p != "admin"])
      error_message = "No team gets admin on a platform repo: admin can edit rulesets and environment reviewers without a PR."
    }
  }
}
