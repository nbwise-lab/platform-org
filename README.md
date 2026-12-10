# platform-org

Part of **nbwise-lab**, a personal learning lab: building a multi-account AWS platform
with Terraform and GitHub Actions, the way a small platform team would. It is a work in
progress and runs no production workloads.

This repository holds the Terraform roots of the AWS management account:

| Folder | Manages |
|---|---|
| [`bootstrap/`](bootstrap/) | Cost alerts, Terraform state storage, the GitHub App key slot |
| [`github/`](github/) | The `nbwise-lab` GitHub organization |

More roots (AWS Organizations, IAM Identity Center) will follow.

Other repositories in the lab:

- `platform-ci`: reusable Terraform workflows and policy gates
- `live-platform`: Terraform for the platform accounts

Reporting a security issue: [`SECURITY.md`](SECURITY.md).
