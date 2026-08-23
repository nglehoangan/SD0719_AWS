# M6 IRSA Runtime Evidence

Validation was performed on 2026-08-26 against `eks-in-practice-dev-eks` in the project's selected Region, `ap-southeast-2`. Project-specific numeric identifiers are redacted in this committed evidence; the live command output was reviewed without redaction.

## Terraform deployment

The reviewed pre-apply plan contained only creates because the environment had been destroyed after M5:

```text
Plan: 54 to add, 0 to change, 0 to destroy.
```

The saved plan applied successfully:

```text
Apply complete! Resources: 54 added, 0 changed, 0 destroyed.
```

The 54 resources included the recreated VPC and EKS environment plus the three M6 resources:

- `aws_iam_policy.application`
- `aws_iam_role.application_irsa`
- `aws_iam_role_policy_attachment.application`

The final `terraform plan -detailed-exitcode` returned exit code `0`:

```text
No changes. Your infrastructure matches the configuration.
```

## Cluster and workload

Both managed nodes were Ready, with one in each private subnet. The Nginx Deployment completed its rollout with two available replicas on separate nodes.

`kubectl describe serviceaccount nginx -n default` showed:

```text
Name:                nginx
Namespace:           default
Annotations:         eks.amazonaws.com/role-arn: arn:aws:iam::<project-id>:role/eks-in-practice-dev-application-irsa
```

The Deployment ServiceAccount query returned:

```text
nginx
```

Both application pods reported `serviceAccount=nginx`, `ready=true`, zero restarts, and `Running` status.

## Temporary verifier pod

The temporary `irsa-verifier` pod used `serviceAccountName: nginx`. Its environment included:

```text
AWS_STS_REGIONAL_ENDPOINTS=regional
AWS_DEFAULT_REGION=ap-southeast-2
AWS_REGION=ap-southeast-2
AWS_ROLE_ARN=arn:aws:iam::<project-id>:role/eks-in-practice-dev-application-irsa
AWS_WEB_IDENTITY_TOKEN_FILE=/var/run/secrets/eks.amazonaws.com/serviceaccount/token
```

`aws sts get-caller-identity` executed inside that pod returned an ARN matching:

```text
arn:aws:sts::<project-id>:assumed-role/eks-in-practice-dev-application-irsa/botocore-session-...
```

This is the application IRSA role, not the managed node group IAM role.

The attached workload permission was also exercised from the pod:

```json
{
  "name": "eks-in-practice-dev-eks",
  "status": "ACTIVE"
}
```

The temporary verifier pod was deleted after validation.

## IAM scope review

The live role trust policy contained both exact `StringEquals` conditions:

```text
aud = sts.amazonaws.com
sub = system:serviceaccount:default:nginx
```

The role had only the custom `eks-in-practice-dev-application` policy attached. Its only permission statement was:

```text
Action   = eks:DescribeCluster
Effect   = Allow
Resource = arn:aws:eks:ap-southeast-2:<project-id>:cluster/eks-in-practice-dev-eks
```

No static credentials, wildcard resources, S3 bucket, or node-role substitution were used.
