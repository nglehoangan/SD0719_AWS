# Final Submission Checklist

Status reflects the repository review performed for Milestone 8 on 2026-08-26.

## Required deliverables

- [x] `terraform/` contains the deployable development root module and dependency lock file.
- [x] `k8s-manifests/` contains ServiceAccount, Deployment, Service, and HPA manifests.
- [x] `iam/` indexes the Terraform-managed IAM policy and IRSA trust policy.
- [x] `screenshots/` contains genuine metrics, HPA, cluster, service, application, and logs evidence.
- [x] `docs/` contains progress, decisions, challenges, requirements, IRSA evidence, and observability evidence.
- [x] `README.md` documents architecture, prerequisites, deployment, verification, and cleanup.

## Documentation review

- [x] Terraform deployment and selected-Region requirement are documented.
- [x] `kubectl` configuration and context checks are documented.
- [x] Kubernetes manifest deployment order is documented.
- [x] IRSA identity and permission verification are documented.
- [x] HPA scale-up and scale-down verification are documented.
- [x] Metrics Server, node metrics, and pod metrics verification are documented.
- [x] Nginx log verification is documented.
- [x] Cleanup order covers Kubernetes resources before Terraform destruction.

## Security review

- [x] `.gitignore` excludes `.terraform/`, Terraform state and plans, kubeconfig, AWS configuration, `.env` files, private keys, and variable value files.
- [x] No `.terraform/` directory is tracked.
- [x] No `terraform.tfstate` or `terraform.tfstate.backup` is tracked.
- [x] No saved Terraform plan is tracked.
- [x] No kubeconfig, AWS credential file, `.env` file, private key, or secret manifest is tracked.
- [x] No tracked text file matches common AWS access-key, secret-key, or private-key patterns.
- [x] `.terraform.lock.hcl` remains tracked for reproducible provider selection.

Ignored local Terraform working data, a saved plan, and local state exist under `terraform/environments/dev/`. They are not committed and must not be force-added or included in a submission archive. Retain them only while needed for Terraform operations or cleanup.

## Evidence review

- [x] IRSA runtime evidence identifies the application role rather than the node role.
- [x] Node and pod health evidence is present.
- [x] Public service and browser response evidence is present.
- [x] Application logs evidence is present.
- [x] Node and pod metrics evidence is present.
- [x] HPA baseline and scale-up evidence is present.
- [x] HPA scale-down to two replicas is shown in `screenshots/m7/10-access-and-hpa-final.png`.
- [x] Final application-access evidence shows the actual LoadBalancer endpoint, Nginx response, and HTTP 200 without a placeholder.

## Final actions for the submitter

- [ ] Review the final diff and rendered Markdown on the repository host.
- [ ] Confirm `git status --short --ignored` shows sensitive local artifacts only as ignored.
- [ ] Confirm `git ls-files` contains no forbidden file.
- [ ] Commit the Milestone 8 documentation changes.
- [ ] Push the final commit and confirm the repository URL and branch required by the assessor.
- [ ] Confirm all screenshot links render on the repository host.
- [ ] Decide whether to keep the AWS resources for assessment or destroy them to reduce cost.
- [ ] If resources are destroyed, confirm Terraform completion and check spend status in **AWS Settings > Billing**.

## Missing evidence

No required technical evidence is missing from the working tree. The remaining unchecked items are submission actions that require the repository owner or assessor workflow, not additional project implementation.
