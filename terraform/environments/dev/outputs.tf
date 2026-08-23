output "vpc_id" {
  description = "ID of the VPC for use by future milestones."
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets for use by future milestones."
  value       = module.vpc.public_subnets
}

output "private_subnet_ids" {
  description = "IDs of the private subnets for use by future milestones."
  value       = module.vpc.private_subnets
}

output "cluster_name" {
  description = "Name of the EKS cluster for later kubectl configuration."
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "Endpoint of the EKS Kubernetes API server."
  value       = module.eks.cluster_endpoint
}

output "oidc_provider_arn" {
  description = "ARN of the EKS OIDC provider for future IRSA roles."
  value       = module.eks.oidc_provider_arn
}

output "application_irsa_role_arn" {
  description = "IAM role ARN to inject into the application ServiceAccount manifest."
  value       = aws_iam_role.application_irsa.arn
}
