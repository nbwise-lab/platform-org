output "state_bucket_name" {
  description = "Goes into every platform-org backend block."
  value       = aws_s3_bucket.state.bucket
}

output "state_kms_key_arn" {
  description = "Goes into backend kms_key_id. Must be the key ARN (not the alias): the bucket policy compares against it."
  value       = aws_kms_key.state.arn
}

output "github_app_private_key_secret_arns" {
  description = "Targets of the one-time `aws secretsmanager put-secret-value`, by role (apply, plan)."
  value       = { for role, secret in aws_secretsmanager_secret.github_app_private_key : role => secret.arn }
}

output "platform_secrets_kms_key_arn" {
  value = aws_kms_key.platform_secrets.arn
}

output "github_actions_role_arns" {
  description = "Roles platform-ci assumes through OIDC, by purpose (plan, apply)."
  value       = { for purpose, role in aws_iam_role.github : purpose => role.arn }
}
