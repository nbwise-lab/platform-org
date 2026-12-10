# Bucket and key are created by the bootstrap root.
terraform {
  backend "s3" {
    bucket       = "nbwise-tfstate-897993777202-us-east-1"
    key          = "platform-org/github/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    kms_key_id   = "arn:aws:kms:us-east-1:897993777202:key/24a51303-5d44-4905-95d9-21417fb36c6a" # ARN, not alias: the bucket policy compares against it
    use_lockfile = true
  }
}
