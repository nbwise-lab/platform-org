output "repositories" {
  description = "Platform repositories and their SSH clone URLs."
  value       = { for k, r in github_repository.platform : k => r.ssh_clone_url }
}

output "repository_ids" {
  description = "Numeric repository IDs (never reused). AWS OIDC trust policies pin repository_id to these."
  value       = { for k, r in github_repository.platform : k => r.repo_id }
}

output "teams" {
  description = "Team slugs (used in CODEOWNERS as @nbwise-lab/<slug>)."
  value       = { for k, t in github_team.this : k => t.slug }
}

output "environments" {
  description = "Deployment environments (repo/env)."
  value       = keys(github_repository_environment.this)
}

output "oidc_subject_claim_keys" {
  description = "Claim keys that make up every OIDC token's sub in this org."
  value       = github_actions_organization_oidc_subject_claim_customization_template.this.include_claim_keys
}
