# App and installation IDs are identifiers, not credentials: the private key is the secret.

locals {
  management_account_id = "897993777202"
  github_org            = "nbwise-lab"
  github_org_id         = "360472983" # numeric org ID; import ID for organization settings

  # Read-only App for plans (a plan runs code from the PR), write App for applies only.
  github_app = {
    plan = { # nbwise-terraform-plan
      app_id                 = "6186816"
      installation_id        = "192173449"
      private_key_secret_arn = "arn:aws:secretsmanager:us-east-1:897993777202:secret:nbwise/platform/github-app/nbwise-terraform-plan/private-key-OCC0un"
    }
    apply = { # nbwise-terraform
      app_id                 = "5896772"
      installation_id        = "185208394"
      private_key_secret_arn = "arn:aws:secretsmanager:us-east-1:897993777202:secret:nbwise/platform/github-app/nbwise-terraform/private-key-xvtcZs"
    }
  }

  # Solo-maintainer review policy; target values in the comments.
  # A second human in local.teams requires the targets (enforced in teams.tf).
  review_policy = {
    required_approvals         = 0     # target: 1
    require_code_owner_review  = false # target: true
    require_last_push_approval = false # target: true
    prevent_self_review        = false # target: true (environments)
  }

  # Owners bypass only by merging a PR, never by pushing to main ("always" was used once, for the first push).
  owner_bypass_mode = "pull_request"

  # Authoritative (teams.tf): members added by hand are removed. Roles: "member" | "maintainer".
  teams = {
    "platform-team" = {
      description = "Owns the platform; approves and applies staging/prod."
      members     = { "ebalbinot" = "maintainer" } # org owner: GitHub forces maintainer
    }
    "security" = {
      description = "Reviews policies (CODEOWNER of platform-ci/policy/); read-only on AWS."
      members     = {}
    }
  }

  humans          = distinct(flatten([for t in local.teams : keys(t.members)]))
  populated_teams = { for k, t in local.teams : k => t if length(t.members) > 0 }
  empty_teams     = { for k, t in local.teams : k => t if length(t.members) == 0 }

  platform_repositories = {
    "platform-org" = {
      description  = "Management-account Terraform roots: bootstrap, organization, identity center, GitHub settings."
      topics       = ["terraform", "aws", "aws-organizations", "platform-engineering"]
      release_tags = false
      team_access  = { "platform-team" = "maintain" }
      environments = {
        # Post-merge plan (no approval) -> apply of that saved plan (approval).
        "management-plan" = { reviewer_teams = [] }
        "management"      = { reviewer_teams = ["platform-team"] }
      }
      # Job names from terraform.yml: renaming a job there blocks every PR until this matches.
      required_checks = ["plan-bootstrap / plan bootstrap", "plan-github / plan github"]
    }
    "platform-ci" = {
      description  = "Reusable Terraform workflows and policy gates, consumed by tag."
      topics       = ["github-actions", "terraform", "opa", "reusable-workflows"]
      release_tags = true                                                  # callers pin @vX.Y.Z -> tags must be immutable
      team_access  = { "platform-team" = "maintain", "security" = "push" } # code owners need write
      environments = {}

      required_checks = []
    }
    "live-platform" = {
      description  = "Live Terraform roots for platform accounts (shared-services, network, Audit/Logs stacks)."
      topics       = ["terraform", "aws", "platform-engineering"]
      release_tags = false
      team_access  = { "platform-team" = "maintain" }
      environments = {} # added per account later

      required_checks = []
    }
  }

  # Flattened view for for_each
  environments = merge([
    for repo, cfg in local.platform_repositories : {
      for env, env_cfg in cfg.environments : "${repo}/${env}" => {
        repository     = repo
        name           = env
        reviewer_teams = env_cfg.reviewer_teams
      }
    }
  ]...)

  release_tag_repositories = { for repo, cfg in local.platform_repositories : repo => cfg if cfg.release_tags }
}

locals {
    fmt_test   = true
}
