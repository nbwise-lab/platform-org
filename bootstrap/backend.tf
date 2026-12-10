terraform {
  backend "s3" {
    bucket       = "nbwise-tfstate-897993777202-us-east-1"
    key          = "platform-org/bootstrap/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    kms_key_id   = "arn:aws:kms:us-east-1:897993777202:key/24a51303-5d44-4905-95d9-21417fb36c6a"
    use_lockfile = true
  }
}