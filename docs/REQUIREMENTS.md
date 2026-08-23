# Requirements Traceability

Statuses are limited to `NOT STARTED`, `IN PROGRESS`, `BLOCKED`, `REVIEW REQUIRED`, and `COMPLETED`. Evidence will be linked only after the associated work has been performed and reviewed.

## Infrastructure

| ID | Requirement | Planned Milestone | Status | Evidence |
|---|---|---|---|---|
| INF-001 | Manage infrastructure with Terraform | M2 | COMPLETED | `terraform/environments/dev/`; `terraform validate` and `terraform plan` passed |
| INF-002 | Provision an AWS VPC | M2 | COMPLETED | Plan: one `10.0.0.0/16` VPC |
| INF-003 | Provision an Amazon EKS cluster | M3 | COMPLETED | EKS 1.36 cluster `ACTIVE`; post-apply Terraform plan reports no changes |
| INF-004 | Provision an EKS managed node group | M3 | COMPLETED | One managed node group `ACTIVE`; exactly two `Ready` `t3.medium` nodes across the two private subnets |
| INF-005 | Configure an EKS OIDC provider | M3 | COMPLETED | OIDC issuer and IAM OIDC provider ARN returned by live AWS/Terraform validation |

## M2 networking

| ID | Requirement | Planned Milestone | Status | Evidence |
|---|---|---|---|---|
| NET-001 | Use one `10.0.0.0/16` VPC | M2 | COMPLETED | Plan: exactly one VPC with the required CIDR |
| NET-002 | Distribute two public and two private subnets across two Availability Zones | M2 | COMPLETED | Plan: four non-overlapping `/24` subnets across `ap-southeast-2a` and `ap-southeast-2b` |
| NET-003 | Route public Internet traffic through an Internet Gateway | M2 | COMPLETED | Plan: one Internet Gateway and public `0.0.0.0/0` route |
| NET-004 | Route private outbound traffic through one NAT Gateway | M2 | COMPLETED | Plan: one NAT Gateway, one EIP, and private `0.0.0.0/0` route |
| NET-005 | Apply EKS-compatible public and private subnet role tags | M2 | COMPLETED | Plan shows `kubernetes.io/role/elb` and `kubernetes.io/role/internal-elb` on the intended subnets |
| NET-006 | Expose only VPC and public/private subnet IDs | M2 | COMPLETED | Plan shows the three required outputs |

## IAM and security

| ID | Requirement | Planned Milestone | Status | Evidence |
|---|---|---|---|---|
| SEC-001 | Integrate workload identity with IRSA | M6 | COMPLETED | `docs/M6_EVIDENCE.md`; pod STS ARN matched the application IRSA role |
| SEC-002 | Define the required IAM policy | M6 | COMPLETED | Live policy allowed only `eks:DescribeCluster` on this cluster; call passed from verifier pod |
| SEC-003 | Associate a Kubernetes ServiceAccount with IRSA | M6 | COMPLETED | Live annotation and projected IRSA environment verified |
| SEC-004 | Do not commit AWS credentials | M0 and ongoing | COMPLETED | `.gitignore`; M2 tracked-file and credential-pattern scan |
| SEC-005 | Do not commit secrets | M0 and ongoing | COMPLETED | `.gitignore`; M2 tracked-file and secret-pattern scan |

## Kubernetes workloads

| ID | Requirement | Planned Milestone | Status | Evidence |
|---|---|---|---|---|
| K8S-001 | Define a Kubernetes Deployment | M4 | COMPLETED | `k8s-manifests/deployment.yaml`; successful rollout with 2/2 available replicas |
| K8S-002 | Define a Kubernetes Service | M4 | COMPLETED | `k8s-manifests/service.yaml`; `screenshots/m7/10-access-and-hpa-final.png` shows the actual load balancer returning HTTP 200 |
| K8S-003 | Configure appropriate resource requests and limits | M4 | COMPLETED | `k8s-manifests/deployment.yaml`; live Deployment configuration verified |
| K8S-004 | Integrate the workload with its ServiceAccount | M6 | COMPLETED | Deployment and both Running application pods used `serviceAccountName: nginx` |

## Autoscaling and metrics

| ID | Requirement | Planned Milestone | Status | Evidence |
|---|---|---|---|---|
| MET-001 | Install and verify Metrics Server | M5 | COMPLETED | Metrics Server `1/1`; Metrics API `Available=True`; runtime output observed |
| MET-002 | Define an HPA with 2–5 replicas and 50% average CPU utilization | M5 | COMPLETED | `k8s-manifests/hpa.yaml`; live HPA reported `cpu: 1%/50%`, min 2, max 5, and valid metric conditions |
| MET-003 | Capture `kubectl top pods` output before and during load | M5 | COMPLETED | `screenshots/m5-metrics-top-pods-before-load.png`; `screenshots/m5-metrics-top-pods-under-load.png` |
| MET-004 | Capture `kubectl top nodes` output | M5 | COMPLETED | `screenshots/m5-metrics-top-nodes.png` |
| MET-005 | Demonstrate HPA scaling above 2 replicas under CPU load, without exceeding 5 | M5 | COMPLETED | HPA reached 74% CPU and scaled 2→3; after cleanup it returned 3→2 |

## Logging and verification

| ID | Requirement | Planned Milestone | Status | Evidence |
|---|---|---|---|---|
| VAL-001 | Verify application logs with `kubectl logs` | M7 | COMPLETED | `screenshots/m7/05-logs.png`; successful Nginx HTTP responses captured |
| VAL-002 | Validate pod health | M4 | COMPLETED | 2/2 pods ready and running with zero restarts |
| VAL-003 | Validate service access | M4 | COMPLETED | `screenshots/m7/10-access-and-hpa-final.png` shows the actual internet-facing load balancer endpoint returning HTTP 200 |
| VAL-004 | Validate HPA behavior | M5 | COMPLETED | Live HPA scale-up 2→3 at 75% CPU; `screenshots/m7/10-access-and-hpa-final.png` proves scale-down to 2 replicas |
| VAL-005 | Verify pod identity through IRSA | M6 | COMPLETED | `docs/M6_EVIDENCE.md`; pod STS ARN matched the application IRSA role |

## Documentation and submission

| ID | Requirement | Planned Milestone | Status | Evidence |
|---|---|---|---|---|
| DOC-001 | Maintain a project README | M0 and ongoing | COMPLETED | `README.md`; final architecture, deployment, verification, and cleanup guide |
| DOC-002 | Submit Terraform source | M1–M2 | COMPLETED | `terraform/environments/dev/` |
| DOC-003 | Submit Kubernetes manifests | M4–M6 | COMPLETED | Deployment, Service, HPA, and IRSA ServiceAccount manifests under `k8s-manifests/` |
| DOC-004 | Submit the IAM policy | M6 | COMPLETED | `iam/README.md`; `terraform/environments/dev/irsa.tf`; live scope verified |
| DOC-005 | Capture genuine validation screenshots | M4–M7 | COMPLETED | Four M5 metrics/HPA PNGs and nine M7 observability PNGs under `screenshots/` |
| DOC-006 | Record challenges encountered | M0 and ongoing | COMPLETED | `docs/CHALLENGES.md`; implementation and final-review lessons recorded |
| DOC-007 | Maintain the project in a GitHub repository | M0 and ongoing | REVIEW REQUIRED | Configured `origin`; push not performed |
| DOC-008 | Provide a final submission checklist | M8 | COMPLETED | `docs/SUBMISSION_CHECKLIST.md` |
