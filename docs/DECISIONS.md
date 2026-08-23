# Architecture Decision Log

## DEC-001 — Separate repository concerns

**Status:** Accepted

**Context:** The assignment will contain infrastructure code, Kubernetes definitions, documentation, and evidence.

**Decision:** Store Terraform work under `terraform/`, Kubernetes definitions under `k8s-manifests/`, project documentation under `docs/`, and genuine visual evidence under `screenshots/`.

**Rationale:** Clear boundaries make review, maintenance, and traceability easier.

**Consequences:** Empty directories require `.gitkeep` until implementation or evidence files exist.

## DEC-002 — Reserve an environment-specific Terraform layout

**Status:** Accepted

**Context:** Later Terraform work may need reusable components and environment-specific composition.

**Decision:** Reserve `terraform/modules/`, `terraform/environments/dev/`, and `terraform/iam/` without adding speculative Terraform configuration during M0.

**Rationale:** The layout supports incremental implementation while keeping M0 strictly structural.

**Consequences:** The directories contain only `.gitkeep` files until later milestones.

## DEC-003 — Provision no infrastructure during M0

**Status:** Accepted

**Context:** M0 is limited to requirements and repository foundations.

**Decision:** Do not create Terraform resources, Kubernetes resources, IAM policies, or AWS resources in M0.

**Rationale:** Infrastructure implementation requires later milestone design and review.

**Consequences:** Deployment and runtime validation remain not started.

## DEC-004 — Exclude state but commit the Terraform dependency lock file

**Status:** Accepted

**Context:** Terraform state and variable files can contain sensitive or environment-specific data. Terraform dependency selections should be reproducible.

**Decision:** Ignore Terraform state, local working directories, crash logs, and variable value files. Do not ignore `.terraform.lock.hcl`; commit it once Terraform initialization creates it.

**Rationale:** State must not enter version control, while the dependency lock file records provider selections and supports consistent initialization.

**Consequences:** Contributors must review variable files for safe examples and update the lock file intentionally when provider selections change.

## DEC-005 — Use Nginx for the sample HTTP workload

**Status:** Accepted

**Context:** Milestone 4 requires a simple HTTP application on the existing EKS cluster.

**Decision:** Use the official, explicitly versioned `nginx:1.27.5-alpine` image with two replicas, HTTP health probes, and conservative CPU and memory allocations.

**Rationale:** Nginx provides a small, predictable HTTP workload without requiring a custom image or application configuration.

**Consequences:** The workload serves the image's default page and requires no ECR repository or ConfigMap.

## DEC-006 — Expose Nginx with a native LoadBalancer Service

**Status:** Accepted

**Context:** The assignment requires the sample application to be exposed through a Kubernetes Service of type `LoadBalancer`.

**Decision:** Use a native Kubernetes `LoadBalancer` Service on port 80 without Ingress or AWS-specific annotations.

**Rationale:** This directly satisfies the milestone while avoiding controller and routing features reserved for later work.

**Consequences:** Applying the Service to EKS can provision a chargeable AWS load balancer. Runtime provisioning is not performed in this milestone.

## DEC-007 — Define workload resource requests and limits

**Status:** Accepted

**Context:** The Nginx workload needs predictable scheduling and bounded resource consumption. A later HPA implementation may calculate CPU utilization relative to CPU requests.

**Decision:** Request `100m` CPU and `64Mi` memory per pod, with limits of `250m` CPU and `128Mi` memory.

**Rationale:** These conservative values are suitable for a small demonstration and establish the CPU request required for future utilization-based autoscaling.

**Consequences:** Resource values may need tuning after genuine workload measurements; no HPA is included in Milestone 4.

## DEC-008 — Keep the HPA configuration declarative

**Status:** Accepted

**Context:** Milestone 5 requires repeatable CPU-based autoscaling for the Nginx Deployment.

**Decision:** Store an `autoscaling/v2` HorizontalPodAutoscaler in `k8s-manifests/hpa.yaml`, targeting the `nginx` Deployment with 2–5 replicas and 50% average CPU utilization. Install Metrics Server from its official release manifest rather than copying its upstream resources into this repository.

**Rationale:** A committed HPA is reviewable and reproducible, while the official Metrics Server manifest remains maintained by its upstream project.

**Consequences:** Runtime use requires installing Metrics Server separately and applying the repository manifests. Cluster evidence is still required to prove metrics availability and scaling behavior.

## DEC-009 — Permit only Nginx traffic between worker nodes

**Status:** Accepted

**Context:** The EKS module's default worker security group allowed self-referenced TCP traffic only on ports 1025–65535. Nginx pods use TCP/80, so Service traffic to an endpoint on another worker node timed out and prevented a representative HPA load test.

**Decision:** Add a Terraform-managed, self-referencing TCP/80 ingress rule to the worker node security group.

**Rationale:** This is the smallest rule that restores cross-node connectivity for the existing Nginx workload. It avoids an all-protocol rule or a CIDR-wide source.

**Consequences:** Other workloads using ports outside the module defaults still require explicit, reviewed rules. The change introduces no additional AWS service or billable resource.

## DEC-010 — Use a two-AZ VPC with separated public and private subnets

**Status:** Accepted

**Context:** Milestone 2 needs networking suitable for a future EKS cluster and managed node group while remaining small enough for an assignment environment.

**Decision:** Use a `10.0.0.0/16` VPC in the project's selected Region. Place public CIDRs `10.0.0.0/24` and `10.0.1.0/24`, and private CIDRs `10.0.10.0/24` and `10.0.11.0/24`, across two Availability Zones in matching list order. Tag public subnets for external Kubernetes load balancers and private subnets for internal Kubernetes load balancers.

**Rationale:** The non-overlapping `/24` ranges are easy to understand and leave address space for later growth. Two Availability Zones provide the subnet distribution EKS expects, while public/private separation keeps future worker nodes away from direct inbound Internet routing.

**Consequences:** The assignment has only two-AZ coverage and is not a multi-Region design. All Regional resources must remain in the project selected Region.

## DEC-011 — Compose networking with the community VPC module

**Status:** Accepted

**Context:** Hand-building route tables, associations, gateways, and subnet resources would add repetitive configuration without improving the assignment outcome.

**Decision:** Use `terraform-aws-modules/vpc/aws` from the environment root module, with its major version constrained. Keep CIDRs and Availability Zones configurable through variables and keep common tags in one local value.

**Rationale:** The established community module provides a concise, reviewable composition while retaining explicit inputs for the required topology.

**Consequences:** Terraform initialization requires registry access, and future module major-version upgrades require explicit review.

## DEC-012 — Use one NAT Gateway for the assignment

**Status:** Accepted

**Context:** Private subnets need outbound Internet access, but a NAT Gateway in every Availability Zone would increase recurring lab cost.

**Decision:** Create one NAT Gateway and route both private subnets through it. Public subnets route Internet traffic through the VPC Internet Gateway.

**Rationale:** One NAT Gateway is the cost-conscious choice requested for this assignment and is sufficient for lab validation.

**Consequences:** The NAT Gateway and its Availability Zone are a shared failure point for private outbound traffic. A production high-availability environment commonly uses one NAT Gateway per Availability Zone, accepting the additional cost.

## DEC-013 — Compose EKS with one fixed-size managed node group

**Status:** Accepted

**Context:** Milestone 3 requires one EKS cluster and exactly two `t3.medium` worker nodes while reusing the Milestone 2 network.

**Decision:** Use `terraform-aws-modules/eks/aws` v21 from the existing development environment root and pin the cluster to Kubernetes 1.36, the selected Region's default standard-support version when M3 was implemented. Place one EKS managed node group in `module.vpc.private_subnets` with minimum, desired, and maximum size all set to two and `t3.medium` as its only instance type.

**Rationale:** A managed node group delegates node lifecycle integration to EKS, while fixed scaling values make the assignment's required capacity explicit. Reusing private subnet outputs avoids duplicate networking and prevents intentional public placement of worker nodes.

**Consequences:** The two-node group cannot scale until a later approved configuration change. Nodes depend on the existing NAT Gateway for outbound access, including image retrieval. Kubernetes upgrades require an explicit reviewed configuration change.

## DEC-014 — Establish OIDC and cluster-creator access only

**Status:** Accepted

**Context:** Later milestones need IRSA, and later local validation needs the identity that creates the cluster to administer Kubernetes. Milestone 3 must not create the workload IAM policy, IRSA role, or Kubernetes ServiceAccount.

**Decision:** Enable the EKS module's OIDC provider and cluster-creator administrator access entry. Manage the standard `vpc-cni`, `kube-proxy`, and `coredns` EKS add-ons required for EC2 nodes to join and become Ready; create `vpc-cni` before compute. Enable both private and public Kubernetes API endpoints so later local validation is possible. Keep optional customer-managed KMS and control-plane logging resources outside M3. Expose the cluster name, API endpoint, and OIDC provider ARN as non-secret outputs.

**Rationale:** The OIDC provider is the required trust foundation for a later narrowly scoped IRSA role. The creator access entry provides Kubernetes administration to the provisioning identity without granting additional identities broad access.

**Consequences:** The Terraform caller receives cluster administrator access. Workload permissions remain absent until a later milestone creates a scoped IAM role and ServiceAccount association. Runtime access still depends on provisioning the cluster and configuring `kubectl` with the same authorized identity. The public endpoint remains authenticated but accepts network connections from the module's default `0.0.0.0/0`; a production deployment should restrict this to known administrator CIDRs. EKS-managed encryption remains in effect, but customer-managed key control and control-plane log export would require a later scoped decision.

## DEC-015 — Use a cluster-scoped read permission for IRSA verification

**Status:** Accepted

**Context:** M6 requires a custom workload policy and proof that a pod assumes its IRSA role. The repository has no S3 bucket that can be safely targeted, and creating one only for verification would add unrelated infrastructure.

**Decision:** Allow only `eks:DescribeCluster` on the existing cluster ARN. Trust only the EKS module's existing OIDC provider and require both audience `sts.amazonaws.com` and subject `system:serviceaccount:default:nginx`. Inject the Terraform-generated role ARN into the ServiceAccount manifest at deployment time.

**Rationale:** This demonstrates AWS API access without wildcard resources, static credentials, a new bucket, or reliance on the worker-node role. `aws sts get-caller-identity` provides the primary identity proof and `aws eks describe-cluster` verifies the attached permission.

**Consequences:** The Nginx image remains unchanged and does not contain AWS CLI. Runtime validation uses a temporary AWS CLI pod with the same ServiceAccount. The manifest must be rendered with the documented `sed` substitution after Terraform creates the role.

## DEC-016 — Keep IAM implementation in the deployable Terraform root

**Status:** Accepted

**Context:** The final submission requires a top-level `iam/` deliverable, while the working IAM policy, trust policy, role, and attachment depend directly on EKS module outputs in `terraform/environments/dev/irsa.tf`.

**Decision:** Keep the deployable IAM resources beside the EKS environment that supplies their cluster ARN and OIDC provider. Add `iam/README.md` as the submission index instead of copying generated JSON or maintaining a second implementation.

**Rationale:** One source of truth prevents policy drift and preserves Terraform's dependency graph while making the required deliverable easy to locate.

**Consequences:** Reviewers follow the index to the Terraform source and runtime evidence. The top-level directory contains no credentials, generated policies, or state.

## DEC-017 — Treat evidence as immutable runtime records

**Status:** Accepted

**Context:** Milestones 5–7 already captured genuine cluster evidence. Milestone 8 is a documentation and submission review, not a new runtime validation milestone.

**Decision:** Retain the existing screenshots and evidence records unchanged, link them from the final documentation, and report any absent proof rather than fabricating or recreating results.

**Rationale:** Submission evidence must remain traceable to observed commands and the documented validation date.

**Consequences:** Final unchecked items are limited to owner-controlled commit, push, hosted rendering, and resource-retention decisions.
