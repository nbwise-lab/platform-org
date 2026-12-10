# platform-org/bootstrap

The first Terraform root of the platform. It runs in the AWS management account and
creates what every other root depends on:

- cost alerts (budgets and anomaly detection), in place before anything that costs money
- the encrypted, versioned S3 bucket that holds the Terraform state of every root
- an encrypted Secrets Manager slot for the GitHub App key used by the `github` root

Its own state started local and was then migrated into the bucket it creates. It changes
rarely and is applied locally by the org owner.
