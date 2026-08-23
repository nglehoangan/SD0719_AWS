locals {
  application_namespace       = "default"
  application_service_account = "nginx"
  oidc_provider               = replace(module.eks.cluster_oidc_issuer_url, "https://", "")
}

data "aws_iam_policy_document" "application" {
  statement {
    sid       = "DescribeThisCluster"
    effect    = "Allow"
    actions   = ["eks:DescribeCluster"]
    resources = [module.eks.cluster_arn]
  }
}

resource "aws_iam_policy" "application" {
  name        = "${var.project_name}-${var.environment}-application"
  description = "Allows the application pod to describe only its EKS cluster."
  policy      = data.aws_iam_policy_document.application.json

  tags = local.common_tags
}

data "aws_iam_policy_document" "application_irsa_trust" {
  statement {
    sid     = "AllowApplicationServiceAccount"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [module.eks.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_provider}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_provider}:sub"
      values   = ["system:serviceaccount:${local.application_namespace}:${local.application_service_account}"]
    }
  }
}

resource "aws_iam_role" "application_irsa" {
  name               = "${var.project_name}-${var.environment}-application-irsa"
  description        = "IRSA role for the Nginx application ServiceAccount."
  assume_role_policy = data.aws_iam_policy_document.application_irsa_trust.json

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "application" {
  role       = aws_iam_role.application_irsa.name
  policy_arn = aws_iam_policy.application.arn
}
