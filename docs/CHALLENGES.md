# Challenges

No implementation challenges were recorded during M0.

## M1 — Required command-line tools unavailable

### Challenge

The AWS CLI, Terraform, and kubectl readiness checks could not return version or AWS configuration evidence.

### Cause

The current shell returned `command not found` for `aws`, `terraform`, and `kubectl`.

### Resolution

Installed AWS CLI v2.36.29 for the current user, Terraform v1.15.8 through HashiCorp's Homebrew tap, and kubectl v1.36.4 through Homebrew. All three commands are now available on `PATH`.

### Lesson Learned

Confirm tool discovery before attempting cloud authentication checks; without the AWS CLI, identity, region, credential source, and profile suitability remain unverified.

## M1 — Terraform plan files not ignored

### Challenge

The repository ignore rules cover Terraform state and working files but do not cover saved plan files matching `*.tfplan`.

### Cause

No `*.tfplan` pattern exists in `.gitignore`.

### Resolution

Added `*.tfplan` to `.gitignore` and verified the ignore rule.

### Lesson Learned

Saved Terraform plans can contain sensitive values and should be excluded unless the project has an explicit, reviewed reason to version them.

## M2 — VPC module initially managed unnecessary default resources

### Challenge

The first successful Terraform plan contained 19 resources, including Terraform management of the VPC's default network ACL, default route table, and default security group.

### Cause

The community VPC module manages these default VPC resources unless its three corresponding management inputs are disabled.

### Resolution

Disabled management of the default network ACL, route table, and security group because M2 does not need to customize them. The reviewed plan decreased to 16 resources while preserving the required VPC, subnets, gateways, routes, and associations.

### Lesson Learned

Review module-generated plans resource by resource; valid module defaults can still exceed a milestone's minimum intended management scope.

## M5 — Cross-node pod traffic prevents representative Service load

### Challenge

The disposable BusyBox load generator could not produce enough Nginx CPU utilization to trigger the HPA. Workers routed through the `nginx` Service intermittently timed out.

### Cause

Direct tests from the load-generator pod reached the Nginx endpoint on the same node but timed out against the Nginx endpoint on the other node. Because the Service balances across both endpoints, request workers without a timeout became stuck on the unreachable endpoint. Kube-proxy pods were Running and showed successful rule synchronization, so the evidence points to cross-node pod networking rather than the HPA or Metrics Server.

### Resolution

Confirmed that the Terraform-managed node security group allowed self-referenced TCP only on ports 1025–65535, which excluded the Nginx pod's port 80. Added one self-referencing TCP/80 ingress rule through Terraform; the reviewed plan was `1 added, 0 changed, 0 destroyed`. Direct checks then reached both Nginx pod IPs and the Service. A 300-worker BusyBox test raised HPA CPU to 74%, scaled the Deployment from 2 to 3 replicas, and was deleted; the Deployment later returned to 2 replicas.

### Lesson Learned

Validate pod-to-pod connectivity across nodes before relying on a Service-based HPA load test. The EKS module's minimum node security-group rules do not automatically permit an application's low-numbered port between nodes; add only the required self-referencing port rather than broadly exposing the VPC CIDR.

## M6 — Terraform did not automatically select the authenticated named profile

### Challenge

The first M6 plan failed with `No valid credential sources found` even though the AWS CLI identity check succeeded.

### Cause

The valid short-term credentials belonged to the named `eks-assignment` profile, while the reusable Terraform provider intentionally did not hard-code a local profile name.

### Resolution

Ran Terraform with `AWS_PROFILE=eks-assignment`. A later overlapping drift-check attempt observed an active local state lock; no force-unlock was used. After the owning plan process completed, the drift check ran successfully and returned exit code 0.

### Lesson Learned

Keep personal profile names out of reusable Terraform code and select them through the execution environment. Never force-unlock state while its owning Terraform process is still active.

## M8 — Required IAM deliverable did not exist at the repository root

### Challenge

The final submission structure required `iam/`, but the working IAM and IRSA resources were correctly implemented inside the deployable Terraform environment and only an unrelated `terraform/iam/` placeholder existed.

### Cause

Earlier milestones optimized the Terraform dependency graph but did not add a reviewer-facing index matching the final submission layout.

### Resolution

Added `iam/README.md` to point reviewers to the policy, trust policy, role, and attachment in `terraform/environments/dev/irsa.tf` and to the M6 runtime evidence. The deployable resources were not duplicated.

### Lesson Learned

A submission-oriented repository can use a small index to satisfy discoverability requirements without introducing a second source of truth.

## M8 — Ignored Terraform artifacts remain in the working tree

### Challenge

Local `.terraform/`, saved plan, and state files are present under the Terraform environment even though the final repository must not commit or submit them.

### Cause

They were produced by legitimate initialization, planning, deployment, and drift-validation work.

### Resolution

Verified that all such artifacts are ignored and absent from `git ls-files`; retained them locally because state may still be required for safe resource cleanup. Added explicit final checklist checks against force-adding or archiving them.

### Lesson Learned

Security review must distinguish the local working tree from the versioned submission. Never delete active state merely to make a folder look clean, and never include ignored working data in an archive.

## Template

### Challenge

Describe the observed problem.

### Cause

Record the confirmed cause.

### Resolution

Describe the action that resolved or mitigated it.

### Lesson Learned

Capture a reusable lesson for later milestones.
