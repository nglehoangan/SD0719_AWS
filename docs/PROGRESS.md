# Project Progress

## M0 — Requirement & Repository Foundation

**Status:** COMPLETED

### Objective

Establish a clean, secure, maintainable repository and traceable documentation baseline without implementing or provisioning infrastructure.

### Work completed

- Created the required repository directory skeleton with trackable empty directories.
- Added focused ignore rules for Terraform state and working data, credentials, kubeconfig, secrets, IDE files, and OS artifacts.
- Added the project overview, requirements traceability, decision log, progress tracking, and challenges log.
- Recorded that `.terraform.lock.hcl` is intended to be committed.

### Validation performed

- Inspected Git state, branch, remote, files, and directories.
- Ran whitespace/error checks with `git diff --check`.
- Verified representative ignore rules with `git check-ignore`.
- Verified required documents and directories.
- Scanned file names and source text for sensitive material without printing values.

### Evidence

M0 evidence is the repository structure, documentation files, ignore-rule checks, and security-scan result. No screenshots are required or fabricated for this milestone.

### Remaining work

- Human review and approval of the M0 repository foundation.
- Commit and push only when explicitly authorized.

### Risks

- The configured remote-tracking branch currently appears gone and may require confirmation before a future push.
- Security depends on contributors continuing to review staged content and keeping ignore rules current.

### Next milestone

M1 — Local Tooling & AWS Readiness

## M1 — Local Tooling & AWS Readiness

**Status:** COMPLETED

### Objective

Validate local command-line tooling, AWS access, and the repository security baseline without creating AWS resources.

### Validation results

| Check | Result | Evidence |
| --- | --- | --- |
| AWS CLI | PASS | AWS CLI v2.36.29 (`arm64`) |
| Terraform | PASS | Terraform v1.15.8 on `darwin_arm64` |
| kubectl | PASS | kubectl client v1.36.4; Kustomize v5.8.1 |
| Git | PASS | `git version 2.50.1 (Apple Git-155)` |
| AWS authentication | PASS | `aws login` completed and `aws sts get-caller-identity --profile eks-assignment` returned successfully. Credential source is `login`. |
| AWS account | REVIEW | Project account `4917********` authenticated through an assumed `AccountFullAccessRole`; full identifiers were not added to documentation. |
| AWS region | PASS | Project selected Region is `ap-southeast-2`, confirmed by `aws configure get region --profile eks-assignment`. |
| AWS profiles | PASS | Dedicated profile `eks-assignment` is configured and is the only profile returned by `aws configure list-profiles`. |
| Repository security | PASS | Terraform working data, state, saved plans, crash logs, variable files, AWS configuration, kubeconfig, environment files, and private keys are ignored. `git ls-files` returned no tracked files, so no credential or secret file is tracked. |
| AWS resources created | PASS | No provisioning commands were run during M1; expected M1 infrastructure cost is `$0`. |

### Commands executed

- `pwd`
- `aws --version`
- `terraform version`
- `kubectl version --client`
- `git --version`
- `git status --short --branch`
- `aws configure get region`
- `aws configure list`
- `aws configure list-profiles`
- `git ls-files`

AWS CLI v2, Terraform, kubectl, and the AWS Agent Toolkit were installed without initializing Terraform, querying a Kubernetes cluster, or provisioning AWS resources. Browser-based `aws login` uses temporary credentials for the dedicated `eks-assignment` profile. The Agent Toolkit installed 19 default AWS skills for Codex, configured `aws-mcp` to use that profile, and returned the available-skills catalog successfully.

### Completion notes

- Temporary login credentials are valid for up to 12 hours; renew them with `aws login --region ap-southeast-2 --profile eks-assignment` when required.
- Regional project resources must use `ap-southeast-2`. The Agent Toolkit MCP service itself uses its required `us-east-1` endpoint.
- No AWS resources were created and M1 infrastructure cost remains `$0`.

## M2 — Terraform VPC

**Status:** COMPLETED

### Objective

Implement the networking foundation for a future EKS cluster and managed node group without creating EKS, IAM, or Kubernetes resources.

### Work completed

- Added an environment root module using `terraform-aws-modules/vpc/aws`.
- Configured one VPC, two public subnets, and two private subnets across two Availability Zones in `ap-southeast-2`.
- Configured an Internet Gateway and one cost-conscious NAT Gateway.
- Added EKS-compatible subnet role tags, common project tags, configurable networking inputs, and the three required outputs.

### Validation performed

| Check | Result | Evidence |
| --- | --- | --- |
| `terraform fmt -check -recursive` | PASS | Final recursive formatting check exited successfully. |
| `terraform init` | PASS | Initialized VPC module v6.7.0 and AWS provider v6.61.0; generated `.terraform.lock.hcl`. |
| `terraform validate` | PASS | `Success! The configuration is valid.` |
| `terraform plan` | PASS | `Plan: 16 to add, 0 to change, 0 to destroy.` |
| Plan topology review | PASS | Exactly one VPC, four subnets, one IGW, one NAT Gateway/EIP, two route tables, two default routes, and four associations. |
| Scope review | PASS | No EKS, managed node group, IAM, OIDC, Kubernetes, or unrelated service resources appear. |
| Security review | PASS | No tracked credentials, secrets, state, variable values, or saved plans were found; Terraform local data is ignored. |
| `git diff --check` | PASS | No whitespace errors. |

### Plan details

- VPC: `10.0.0.0/16`, DNS support and DNS hostnames enabled.
- Public: `10.0.0.0/24` in `ap-southeast-2a` and `10.0.1.0/24` in `ap-southeast-2b`, with public IP mapping and the external ELB role tag.
- Private: `10.0.10.0/24` in `ap-southeast-2a` and `10.0.11.0/24` in `ap-southeast-2b`, with the internal ELB role tag.
- Routing: public `0.0.0.0/0` through the Internet Gateway and private `0.0.0.0/0` through the single NAT Gateway.
- Outputs: VPC ID, public subnet IDs, and private subnet IDs.

### Cost and availability note

The single NAT Gateway is intentionally cost-conscious for this assignment. It is a shared Availability Zone dependency; a production high-availability design may use one NAT Gateway per Availability Zone at additional cost. No resources were applied during M2.

### Remaining work

- Human review and commit/push when authorized.
- Run `terraform apply` only in a separately authorized deployment step; it was intentionally not run for M2.

## M3 — Terraform EKS

**Status:** COMPLETED

### Objective

Define one EKS cluster, one fixed-size EKS managed node group, and the OIDC provider required for future IRSA while reusing the Milestone 2 VPC.

### Implementation completed

- Added `terraform-aws-modules/eks/aws` v21 to the existing development root module and pinned Kubernetes 1.36, the selected Region's current default standard-support version.
- Reused the existing VPC and placed the managed node group in the two existing private subnets.
- Configured exactly two `t3.medium` workers by setting minimum, desired, and maximum size to two.
- Enabled the EKS OIDC provider as the foundation for a later IRSA role.
- Enabled cluster-creator administrator access through an EKS access entry for later `kubectl` validation.
- Enabled private and public Kubernetes API endpoints for later local validation; the authenticated public endpoint currently uses the module default `0.0.0.0/0` network allowlist.
- Kept optional customer-managed KMS and control-plane logging resources out of this milestone.
- Managed the standard `vpc-cni`, `kube-proxy`, and `coredns` EKS add-ons required by module v21 for standard EC2 node networking and cluster operation; no Metrics Server or workload add-on was installed.
- Added non-secret outputs for cluster name, cluster endpoint, and OIDC provider ARN.
- Added no Kubernetes workloads, autoscaling, Metrics Server, workload IAM policy or role, ServiceAccount, Karpenter, Fargate, or EKS Auto Mode resources.

### Validation performed

| Check | Result | Evidence |
| --- | --- | --- |
| `terraform fmt -recursive` | PASS | Formatting completed successfully. |
| `terraform fmt -recursive -check` | PASS | Final recursive formatting check exited successfully. |
| `terraform init` | PASS | Initialized EKS module v21.25.0, retained AWS provider v6.61.0, and updated the dependency lock file. The first sandboxed attempt could not resolve `registry.terraform.io`; the approved network retry succeeded. |
| `terraform validate` | PASS | `Success! The configuration is valid.` The sandboxed provider handshake was blocked; the approved retry succeeded. |
| Initial `terraform plan` | PASS | Initial provisioning plan: `47 to add, 0 to change, 0 to destroy`. An earlier draft identified the need to pin Kubernetes 1.36; the corrected plan exited successfully. |
| Plan EKS topology | PASS | Exactly one EKS cluster, one managed node group, and one IAM OIDC provider. |
| Plan node configuration | PASS | Only `t3.medium`; minimum, desired, and maximum size are all two; node-group subnet input references `module.vpc.private_subnets`. |
| Initial `terraform apply` | RECOVERED | VPC, EKS cluster, OIDC provider, and access entry succeeded. The managed node group failed with `NodeCreationFailure` because module v21 hardcodes legacy add-on bootstrap off and no core EKS add-ons existed. |
| Recovery plan/apply | PASS | Added only the standard `vpc-cni`, `kube-proxy`, and `coredns` EKS add-ons, replaced the failed node group, and removed the failed group: `4 added, 0 changed, 1 destroyed`. |
| Plan scope | PASS | No Kubernetes workload, Helm, Fargate, Karpenter, workload IAM policy, ServiceAccount, HPA, Metrics Server, or application resource was created. |
| Cluster access | PASS | One creator access entry associates only the provisioning role with cluster-scoped `AmazonEKSClusterAdminPolicy`. |
| EKS runtime | PASS | Cluster is `ACTIVE` on Kubernetes 1.36; OIDC issuer is present; exactly one managed node group is `ACTIVE` with no health issues. |
| Node runtime | PASS | `kubectl get nodes` returned exactly two `Ready` nodes, both `t3.medium`, one in each selected Availability Zone, with private IPs and no external IPs. |
| Core system pods | PASS | Two VPC CNI pods, two kube-proxy pods, and two CoreDNS pods are Running. |
| Post-apply drift check | PASS | `terraform plan -detailed-exitcode` returned exit code 0 and `No changes`. |
| Project plan-tier check | REVIEW REQUIRED | `aws freetier get-account-plan-state` returned `ResourceNotFoundException: Missing data for account`; FREE versus PAID status could not be confirmed through this API. |
| `git diff --check` | PASS | Final result recorded after documentation and security review. |

The initial 47 creates included the 16 M2 networking resources plus required EKS support resources such as cluster/node IAM roles, security groups, access configuration, and the node launch template. Provisioning and runtime validation are now complete.

### Runtime evidence

- Local kubeconfig context: `eks-in-practice-dev-eks`.
- Cluster: `ACTIVE`, Kubernetes 1.36.
- Managed node group: `ACTIVE`, min/desired/max `2/2/2`, only `t3.medium`, no health issues.
- Nodes: exactly two `Ready`, one in `ap-southeast-2a` and one in `ap-southeast-2b`, using private addresses only.
- OIDC: live issuer and IAM provider ARN confirmed.
- Terraform: post-apply plan reports no drift.

### Risks

- EKS control-plane, two EC2 nodes, and the existing NAT Gateway incur charges after apply.
- The assignment's fixed two-node configuration provides no scaling headroom.
- The single NAT Gateway remains a shared Availability Zone dependency for private-node outbound traffic.
- The public Kubernetes API endpoint should be restricted to known administrator CIDRs for a production deployment.
- AWS project FREE/PAID plan status could not be retrieved because the plan-state API reported missing account metadata; confirm the current plan and spend status in AWS Settings.

## M4 — Kubernetes Workload

**Status:** COMPLETED

### Objective

Define a small Nginx application for the existing EKS cluster without deploying it or adding later-milestone features.

### Work completed

- Added a two-replica Nginx Deployment using an explicitly versioned official image.
- Added HTTP readiness and liveness probes on port 80.
- Added conservative CPU and memory requests and limits.
- Added a native Kubernetes LoadBalancer Service on port 80 with a selector matching the Deployment pod labels.
- Kept HPA, Metrics Server, IRSA, Ingress, ECR, CI/CD, and additional AWS infrastructure outside this milestone.

### Validation performed

- Confirmed the `eks-in-practice-dev-eks` Kubernetes context targets the EKS cluster in the selected Region, `ap-southeast-2`.
- Ran `kubectl apply --dry-run=client -f k8s-manifests/deployment.yaml -f k8s-manifests/service.yaml`; both the Deployment and Service passed client-side dry-run validation using the cluster's API schema.
- Parsed both files with a local YAML parser and inspected their Kubernetes fields and matching selectors.
- Checked the working diff for whitespace errors.
- Inspected manifest selectors, YAML structure, duplication, sensitive content, and out-of-scope features.
- Applied only `deployment.yaml` and `service.yaml`; the M5 HPA manifest was not applied.
- Confirmed the Deployment rollout completed with 2/2 available replicas. Both pods were `Running`, ready, and had zero restarts on separate worker nodes.
- Confirmed the Service selected both pod endpoints and provisioned an internet-facing AWS load balancer with both worker instances `InService`.
- Confirmed the public endpoint returned HTTP `200` with the default Nginx page. Pod logs also showed successful HTTP `200` probe and external requests.

### Evidence

Milestone 4 evidence includes the committed manifests, successful client-side dry-run, Deployment rollout, pod and Service status, AWS load balancer health, HTTP `200` response, and Nginx access logs observed on 2026-08-25. No screenshot evidence was fabricated.

### Remaining work

- Human review of the manifests and runtime evidence.
- Decide whether to retain the workload for M5 or delete the Deployment and chargeable LoadBalancer Service after review.

### Risks

- A Service of type `LoadBalancer` can incur AWS charges after it is applied.
- Resource values are initial demonstration settings and have not been tuned from runtime measurements.
- The AWS project plan-state API returned `ResourceNotFoundException: Missing data for account`; confirm the plan and spend limit in AWS Settings > Billing.

## M5 — Metrics Server & Horizontal Pod Autoscaler

**Status:** COMPLETED

### Objective

Enable Kubernetes resource metrics and configure CPU-based horizontal scaling for the existing Nginx Deployment without provisioning additional AWS infrastructure.

### Implementation completed

- Added a declarative `autoscaling/v2` HPA targeting the `nginx` Deployment.
- Configured 2 minimum replicas, 5 maximum replicas, and a 50% average CPU utilization target.
- Confirmed the existing Deployment already requests `100m` CPU, which supports utilization-based HPA calculations.
- Documented installation of the official Metrics Server release manifest and verification with `kubectl top nodes` and `kubectl top pods`.
- Documented a disposable BusyBox load generator, HPA observation, cleanup, scale-down verification, and the expected screenshot evidence.
- Added no Terraform changes or additional AWS infrastructure.

### Validation performed

- `git diff --check` passed with no whitespace errors.
- Offline YAML parsing and field checks passed for all three manifests, including the HPA target, replica bounds, CPU target, Deployment CPU request, and Service selector.
- Confirmed the EKS cluster in `ap-southeast-2` has two Ready Kubernetes 1.36 nodes and the Nginx Deployment has two available replicas.
- Installed the official Metrics Server release manifest; its Deployment reached `1/1` available and the `v1beta1.metrics.k8s.io` APIService reported `Available=True`.
- Successfully ran `kubectl top nodes` and `kubectl top pods`; baseline Nginx CPU was approximately `1m` per pod.
- Applied the HPA and verified a valid 50% CPU metric, minimum 2 replicas, maximum 5 replicas, and active scaling conditions.
- Diagnosed cross-node TCP/80 timeouts as a missing self-referencing port 80 rule on the Terraform-managed worker security group.
- Applied a reviewed Terraform plan containing exactly one addition: worker-to-worker TCP/80 ingress (`1 added, 0 changed, 0 destroyed`).
- Verified the temporary BusyBox pod could reach both Nginx pod IPs and the `nginx` Service after the fix.
- Ran a 300-worker disposable BusyBox HTTP load test. HPA CPU reached 74% against the 50% target and the Deployment scaled from 2 to 3 healthy replicas.
- Deleted the load-generator pod, observed CPU return to 1%, and confirmed the Deployment eventually scaled down from 3 to its minimum of 2 replicas.
- Repeated the validated test for final evidence: HPA reached 75% CPU, all 3 replicas became Ready, and the Deployment returned to 2 replicas after cleanup.
- Captured and visually verified all four required PNG evidence files from live `kubectl` output.

### Completion state

- M5 runtime validation completed successfully before teardown.
- The declarative manifests and evidence remain in the repository for reproducibility and submission.
- No load-generator pod remained when cleanup began.

### Post-completion cleanup

On 2026-08-26, the Nginx `LoadBalancer` Service was deleted first and both Classic ELB and ELBv2 APIs confirmed that its load balancer was gone. A reviewed Terraform destroy plan (`0 add, 0 change, 51 destroy`) then removed the EKS cluster, managed node group, NAT Gateway, Elastic IP, VPC networking, security groups, OIDC provider, and project IAM roles. Terraform state is empty, and follow-up AWS API checks returned no matching EKS cluster, worker instance, active NAT Gateway, project Elastic IP, load balancer, or VPC.

### Evidence

- `screenshots/m5-metrics-top-nodes.png` — captured and verified
- `screenshots/m5-metrics-top-pods-before-load.png` — captured and verified
- `screenshots/m5-hpa-scaled-under-load.png` — captured and verified at 75% CPU and 3 replicas
- `screenshots/m5-metrics-top-pods-under-load.png` — captured and verified with 3 pod metrics

## M6 — IAM Roles for Service Accounts

**Status:** COMPLETED

### Objective

Give the Nginx workload a narrowly scoped AWS identity through IRSA, reusing the OIDC provider already managed by the EKS module.

### Implementation completed

- Added a custom IAM policy allowing only `eks:DescribeCluster` on this EKS cluster.
- Added an IRSA IAM role whose web-identity trust requires the existing cluster OIDC provider, audience `sts.amazonaws.com`, and the exact subject `system:serviceaccount:default:nginx`.
- Attached the custom policy to the role and exposed its ARN as a non-sensitive Terraform output.
- Added the `default/nginx` ServiceAccount manifest with an injected role ARN and configured the Nginx Deployment to use it explicitly.
- Documented a temporary AWS CLI pod for runtime proof without changing the production Nginx image.
- Added no S3 bucket, HPA, Metrics Server, logging, static AWS credential, or unrelated infrastructure.

### Validation completed

- `terraform init`, `terraform fmt -check -recursive`, and `terraform validate` passed.
- Reviewed the recreation plan: `54 to add, 0 to change, 0 to destroy`. It contained the expected environment resources and exactly the three new M6 IAM resources.
- Applied the saved plan successfully: `54 added, 0 changed, 0 destroyed`.
- Confirmed both managed nodes were Ready in separate private subnets and the Nginx Deployment completed with two Ready replicas.
- Confirmed `default/nginx` had the IRSA role annotation, the Deployment selected it explicitly, and both application pods ran with it.
- Confirmed a temporary AWS CLI pod with the same ServiceAccount received `AWS_ROLE_ARN` and `AWS_WEB_IDENTITY_TOKEN_FILE`.
- Ran `aws sts get-caller-identity` inside the pod and confirmed the ARN used `assumed-role/eks-in-practice-dev-application-irsa`, not the worker-node role.
- Ran `aws eks describe-cluster` inside the pod and received `ACTIVE`, proving the custom policy attachment worked.
- Inspected the live trust policy and confirmed exact audience and subject conditions; inspected the permission policy and confirmed one action on one cluster ARN.
- Deleted the temporary verifier pod.
- Final `terraform plan -detailed-exitcode` returned exit code 0 and `No changes`.
- Kubernetes YAML parsing, `git diff --check`, state-ignore checks, and the tracked credential-pattern scan passed.

### Evidence

- [M6 IRSA runtime evidence](M6_EVIDENCE.md)

### Current environment

The recreated EKS control plane, two `t3.medium` nodes, NAT Gateway, and related network resources remain deployed and incur charges. The Nginx Deployment and IRSA ServiceAccount remain running for review; the temporary verifier pod was removed.

## M7 — Observability & Evidence

**Status:** COMPLETED

### Objective

Collect evidence proving that the deployed EKS cluster and application are healthy and observable without adding infrastructure, AWS services, or changing the Terraform architecture.

### Completed

- Evidence template created.
- All nine live-cluster screenshots captured and visually verified.
- Verification commands documented.
- Repository definitions verified for Metrics Server installation, the HPA, application Deployment, Service, and IRSA implementation.
- Confirmed two Ready EKS nodes and healthy system and application pods.
- Confirmed the public Nginx load balancer returned the application page and application logs contained successful HTTP responses.
- Confirmed Metrics Server was `1/1`, its APIService was available, and both node and pod metrics were returned.
- Ran a bounded 25-worker BusyBox load test with a 180-second deadline; HPA CPU reached 75% against the 50% target and the Deployment scaled from 2 to 3 Ready replicas.
- Deleted the temporary load-generator pod after testing and confirmed the Deployment returned to its minimum of 2 Ready replicas following the HPA stabilization window.

### Remaining

- None for Milestone 7.

### Evidence locations

- [M7 observability evidence template](evidence/M7_OBSERVABILITY.md)
- [`screenshots/m7/` capture guide](../screenshots/m7/README.md)

### Constraints

- No live command output or screenshots have been fabricated.
- No Terraform architecture, Terraform source, or Kubernetes manifest source was changed for M7.
- Metrics Server, the existing HPA manifest, and the existing LoadBalancer Service manifest were applied because those required runtime components were absent when evidence collection began. The LoadBalancer Service provisions a chargeable AWS load balancer while it remains deployed.

## M8 — Final Documentation & Submission

**Status:** COMPLETED

### Objective

Review the complete EKS project, improve final documentation, verify required deliverables and evidence, and perform a tracked-content security review before submission.

### Completed

- Rewrote `README.md` around the final project, including architecture, prerequisites, Terraform deployment, `kubectl` setup, manifest deployment, IRSA, HPA, metrics, logs, and cleanup.
- Added `iam/README.md` so the required top-level IAM deliverable points to the single Terraform source of truth and M6 evidence.
- Added `docs/SUBMISSION_CHECKLIST.md` with deliverable, documentation, security, evidence, and owner-controlled final-action checks.
- Updated the progress, architecture decision, and challenges logs for the final repository state.
- Verified the required `terraform/`, `k8s-manifests/`, `iam/`, `screenshots/`, and `docs/` directories and `README.md`.
- Verified all expected Terraform, Kubernetes, IAM/IRSA, observability, and screenshot deliverables are present.
- Inspected tracked filenames and tracked text for forbidden artifacts and common credential or private-key patterns.
- Confirmed that local Terraform working data, plans, and state are ignored and not tracked.

### Validation

- `terraform fmt -check -recursive`: PASS.
- `terraform validate`: PASS.
- Kubernetes YAML parse: PASS.
- Required README sections: PASS.
- Required deliverable paths: PASS.
- Tracked forbidden-filename scan: PASS.
- Tracked credential-pattern scan: PASS.
- Markdown link target check: PASS.
- `git diff --check`: PASS.

### Missing evidence

No required technical evidence is missing from the working tree. Commit, push, hosted Markdown rendering, repository URL confirmation, and the keep-or-destroy decision remain owner-controlled submission actions.

### Security note

Ignored `.terraform/`, `m6.tfplan`, `terraform.tfstate`, and `terraform.tfstate.backup` exist locally under `terraform/environments/dev/`. They are intentionally excluded from Git and must not be force-added or included in a submission archive. The state should be retained until the deployed resources are either intentionally kept for assessment or safely destroyed.

### Cost note

The last recorded environment state indicates that the EKS control plane, two EC2 nodes, NAT Gateway, and load balancer remain deployed and incur charges. The submitter must decide whether to keep them for assessment or run the documented cleanup, then check spend status in **AWS Settings > Billing**.

## M8 — Final Audit Closure

**Status:** COMPLETED

### Completed

- Revalidated the live cluster in the project's selected `ap-southeast-2` Region: two Ready nodes, two Ready Nginx replicas, a healthy Metrics Server, and the expected IRSA ServiceAccount annotation.
- Verified the actual public LoadBalancer endpoint returned the Nginx page with HTTP 200.
- Captured `screenshots/m7/10-access-and-hpa-final.png` with the actual endpoint and final HPA scale-down state: CPU `1%/50%`, HPA replicas `2`, and Deployment `2/2` Ready and Available.
- Added explicit `namespace: default` metadata to all namespaced application manifests.
- Pinned the documented Metrics Server manifest to the validated running version, `v0.9.0`.
- Updated requirements traceability, observability evidence, screenshot index, and the submission checklist.

### Remaining

- No technical assignment or evidence work remains. Commit, push, hosted rendering verification, and the keep-or-destroy decision remain owner-controlled submission actions.
