# IAM Deliverable Index

IAM resources are managed declaratively with Terraform rather than duplicated as standalone JSON files.

- The least-privilege application policy is defined by `data.aws_iam_policy_document.application` in [`../terraform/environments/dev/irsa.tf`](../terraform/environments/dev/irsa.tf).
- The IRSA trust policy is defined by `data.aws_iam_policy_document.application_irsa_trust` in the same file.
- The role trusts only the cluster OIDC provider and the `system:serviceaccount:default:nginx` subject.
- The workload policy permits only `eks:DescribeCluster` on the project cluster ARN.

Runtime validation is recorded in [`../docs/M6_EVIDENCE.md`](../docs/M6_EVIDENCE.md). No credentials, generated policy exports, or Terraform state belong in this directory.
