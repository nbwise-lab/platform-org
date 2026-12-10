# platform-org/github

Manages the `nbwise-lab` GitHub organization as code: organization settings, the
platform repositories, teams, branch and tag rulesets, deployment environments and
GitHub Actions policy.

- Terraform authenticates as a GitHub App. Its private key stays in AWS Secrets
  Manager and is never written to Terraform state.
- State is stored remotely in S3, encrypted and locked.
- Changes reach `main` only through pull requests. The org owner applies them today;
  a CI pipeline will take over.
