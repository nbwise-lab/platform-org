output "state_bucket_name" {
  description = "Goes into every platform-org backend block."
  value       = aws_s3_bucket.state.bucket
}

output "state_kms_key_arn" {
  description = "Goes into backend kms_key_id. Must be the key ARN (not the alias): the bucket policy compares against it."
  value       = aws_kms_key.state.arn
}

output "github_app_private_key_secret_arn" {
  description = "Target of the one-time `aws secretsmanager put-secret-value`."
  value       = aws_secretsmanager_secret.github_app_private_key.arn
}

output "platform_secrets_kms_key_arn" {
  value = aws_kms_key.platform_secrets.arn
}
