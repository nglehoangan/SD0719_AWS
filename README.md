# AWS EKS in Practice

## Project overview

This project provisions a small Amazon EKS environment with Terraform and deploys an autoscaled Nginx workload with Kubernetes manifests. It demonstrates VPC design, an EKS managed node group, IAM Roles for Service Accounts (IRSA), Metrics Server, Horizontal Pod Autoscaling (HPA), application access, metrics, and logs.

The implementation was validated in the project's selected Region, `ap-southeast-2`. Before deploying, confirm your project Region in **AWS Settings > View all projects > Overview > Additional Info > Region** and change the Terraform Region and Availability Zones together if your project uses a different Region. All Regional resources must remain in that selected Region.

## Architecture

```text
Internet
   |
AWS load balancer
   |
Kubernetes Service (nginx:80)
   |
Nginx Deployment (2 replicas minimum)
   |                         |
HPA <- Metrics Server        ServiceAccount (nginx)
                                 |
                         EKS OIDC provider
                                 |
                     scoped application IAM role

VPC (10.0.0.0/16)
├── two public subnets  -> load balancer and NAT gateway routing
└── two private subnets -> two t3.medium EKS managed nodes
```

Terraform creates the VPC, subnets, Internet and NAT gateways, EKS cluster, managed node group, OIDC provider, and the scoped IRSA policy and role. Kubernetes manifests create the ServiceAccount, Nginx Deployment, public LoadBalancer Service, and HPA. The IRSA policy permits only `eks:DescribeCluster` on this cluster; no static AWS credentials are stored in the workload.

## Repository structure

```text
.
├── terraform/environments/dev/  # deployable Terraform root module
├── terraform/modules/           # reserved for reusable modules
├── terraform/iam/               # retained Terraform IAM layout marker
├── k8s-manifests/               # ServiceAccount, Deployment, Service, HPA
├── iam/                          # IAM deliverable index and source locations
├── screenshots/                  # M5 and M7 runtime evidence
├── docs/                         # decisions, progress, challenges, evidence
└── README.md
```

## Prerequisites

- An AWS project on the paid plan with access to EKS and the required supporting services.
- The project's selected Region and two Availability Zones in that Region.
- AWS CLI v2 with an authenticated named profile.
- Terraform `>= 1.10`.
- `kubectl` compatible with the deployed Kubernetes version.
- Git and a POSIX-compatible shell.
- Permission to create VPC, EC2, EKS, IAM, and Elastic Load Balancing resources.
- A reviewed spend limit and billing status in **AWS Settings > Billing**. EKS, EC2 nodes, NAT Gateway, and the load balancer incur charges.

The validated environment used the profile `eks-assignment`. Authenticate when needed:

```shell
aws login --region ap-southeast-2 --profile eks-assignment
aws sts get-caller-identity --profile eks-assignment
```

## Terraform deployment

Run Terraform from the development root module. Select the AWS profile through the environment rather than hard-coding it in the provider.

```shell
cd terraform/environments/dev
export AWS_PROFILE=eks-assignment
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan -out=deployment.tfplan
terraform apply deployment.tfplan
```

Review the plan before applying. It should create resources only in the project's selected Region. Do not commit `.terraform/`, `*.tfplan`, `terraform.tfstate`, or `terraform.tfstate.backup`.

## Configure kubectl

From `terraform/environments/dev/`:

```shell
aws eks update-kubeconfig \
  --name "$(terraform output -raw cluster_name)" \
  --region ap-southeast-2 \
  --profile eks-assignment
kubectl config current-context
kubectl get nodes
```

Both managed nodes should report `Ready`. Never copy or commit the generated kubeconfig.

## Deploy Kubernetes manifests

Metrics Server is required for `kubectl top` and the CPU-based HPA:

```shell
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/download/v0.9.0/components.yaml
kubectl rollout status deployment/metrics-server -n kube-system
```

Render the Terraform-generated IRSA role ARN into the ServiceAccount manifest, then apply the workload in dependency order:

```shell
export IRSA_ROLE_ARN="$(terraform output -raw application_irsa_role_arn)"
sed "s|\${IRSA_ROLE_ARN}|${IRSA_ROLE_ARN}|" ../../../k8s-manifests/serviceaccount.yaml | kubectl apply -f -
kubectl apply -f ../../../k8s-manifests/deployment.yaml
kubectl apply -f ../../../k8s-manifests/service.yaml
kubectl apply -f ../../../k8s-manifests/hpa.yaml
kubectl rollout status deployment/nginx -n default
kubectl get pods,service,hpa -n default
```

The Service can take several minutes to receive an external address. Retrieve it with `kubectl get service nginx` and test it with `curl http://<EXTERNAL-ADDRESS>`.

## IRSA verification

Verify the ServiceAccount annotation and the Deployment association:

```shell
kubectl describe serviceaccount nginx -n default
kubectl get deployment nginx -n default \
  -o jsonpath='{.spec.template.spec.serviceAccountName}{"\n"}'
```

Use a disposable AWS CLI pod with the same ServiceAccount to prove the assumed identity and scoped permission:

```shell
kubectl run irsa-verifier \
  --image=public.ecr.aws/aws-cli/aws-cli:2.36.29 \
  --restart=Never \
  --overrides='{"spec":{"serviceAccountName":"nginx"}}' \
  --command -- sleep 3600
kubectl wait --for=condition=Ready pod/irsa-verifier -n default --timeout=120s
kubectl exec -n default irsa-verifier -- env | grep '^AWS_'
kubectl exec -n default irsa-verifier -- aws sts get-caller-identity
kubectl exec -n default irsa-verifier -- aws eks describe-cluster \
  --name "$(terraform output -raw cluster_name)" \
  --region ap-southeast-2 \
  --query 'cluster.{name:name,status:status}'
kubectl delete pod irsa-verifier -n default
```

The STS ARN should contain `assumed-role/eks-in-practice-dev-application-irsa/`, not the managed node role. Evidence from the validated run is in [docs/M6_EVIDENCE.md](docs/M6_EVIDENCE.md).

## HPA verification

Capture the baseline, start a bounded load generator, and watch the HPA:

```shell
kubectl get hpa nginx
kubectl top pods -l app=nginx
kubectl run load-generator --image=busybox:1.36.1 --restart=Never \
  --overrides='{"spec":{"activeDeadlineSeconds":180}}' -- \
  /bin/sh -c 'worker=1; while [ $worker -le 25 ]; do while true; do wget -q -T 2 -O- http://nginx.default.svc.cluster.local. >/dev/null 2>&1 || true; done & worker=$((worker + 1)); done; wait'
kubectl get hpa nginx --watch
```

In another terminal, run `kubectl top pods -l app=nginx` and `kubectl get deployment nginx`. CPU above the 50% target should scale the Deployment above its minimum of 2, without exceeding 5. Stop the watch, delete the generator, and allow the HPA stabilization window to return the Deployment to 2 replicas:

```shell
kubectl delete pod load-generator --ignore-not-found
kubectl get hpa nginx --watch
```

## Metrics verification

```shell
kubectl get deployment metrics-server -n kube-system
kubectl get apiservice v1beta1.metrics.k8s.io
kubectl top nodes
kubectl top pods -n default
```

The Metrics Server Deployment should be available, the Metrics API should report available, and both `kubectl top` commands should return CPU and memory data.

## Logs verification

```shell
POD_NAME="$(kubectl get pods -n default -l app=nginx -o jsonpath='{.items[0].metadata.name}')"
kubectl logs -n default "$POD_NAME"
```

Generate a request through the external service if the log is empty, then repeat the command. The validated observability evidence is indexed in [docs/evidence/M7_OBSERVABILITY.md](docs/evidence/M7_OBSERVABILITY.md).

## Cleanup

Delete Kubernetes resources before Terraform so the external load balancer can be released cleanly:

```shell
kubectl delete pod load-generator irsa-verifier -n default --ignore-not-found
kubectl delete -f ../../../k8s-manifests/hpa.yaml --ignore-not-found
kubectl delete -f ../../../k8s-manifests/service.yaml --ignore-not-found
kubectl delete -f ../../../k8s-manifests/deployment.yaml --ignore-not-found
kubectl delete serviceaccount nginx -n default --ignore-not-found
kubectl delete -f https://github.com/kubernetes-sigs/metrics-server/releases/download/v0.9.0/components.yaml --ignore-not-found
terraform destroy
```

Review the destroy plan and confirm completion. Check **AWS Settings > Billing** afterward. Keep the resources only if they are still needed for review; otherwise destroy them to reduce cost.

## Documentation and submission

- [Submission checklist](docs/SUBMISSION_CHECKLIST.md)
- [Requirements and traceability](docs/REQUIREMENTS.md)
- [Project progress](docs/PROGRESS.md)
- [Architecture decisions](docs/DECISIONS.md)
- [Challenges and lessons learned](docs/CHALLENGES.md)
- [IRSA evidence](docs/M6_EVIDENCE.md)
- [Observability evidence](docs/evidence/M7_OBSERVABILITY.md)

Before submitting, run `git status`, inspect `git ls-files`, and confirm that no state, credentials, kubeconfig, environment file, or secret manifest is tracked.
