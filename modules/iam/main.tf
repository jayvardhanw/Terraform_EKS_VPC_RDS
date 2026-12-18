data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

data "aws_region" "current" {}

locals {
  partition  = data.aws_partition.current.partition
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.region

  admin_principals    = length(var.admin_trusted_principal_arns) > 0 ? var.admin_trusted_principal_arns : ["arn:${local.partition}:iam::${local.account_id}:root"]
  readonly_principals = length(var.readonly_trusted_principal_arns) > 0 ? var.readonly_trusted_principal_arns : ["arn:${local.partition}:iam::${local.account_id}:root"]
}

# -----------------------------------------------------------------------------
# EKS Cluster Control Plane IAM Role
# -----------------------------------------------------------------------------

data "aws_iam_policy_document" "eks_cluster_assume" {
  statement {
    sid     = "AllowEKSClusterAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "eks_cluster" {
  name                 = "${var.name_prefix}-eks-cluster-role"
  assume_role_policy   = data.aws_iam_policy_document.eks_cluster_assume.json
  permissions_boundary = var.permissions_boundary_arn

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
  role       = aws_iam_role.eks_cluster.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/AmazonEKSClusterPolicy"
}

resource "aws_iam_role_policy_attachment" "eks_vpc_resource_controller" {
  role       = aws_iam_role.eks_cluster.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/AmazonEKSVPCResourceController"
}

# -----------------------------------------------------------------------------
# EKS Managed Node Group IAM Role
# -----------------------------------------------------------------------------

data "aws_iam_policy_document" "eks_nodes_assume" {
  statement {
    sid     = "AllowEC2AssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "eks_nodes" {
  name                 = "${var.name_prefix}-eks-node-role"
  assume_role_policy   = data.aws_iam_policy_document.eks_nodes_assume.json
  permissions_boundary = var.permissions_boundary_arn

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "eks_worker_node" {
  role       = aws_iam_role.eks_nodes.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "eks_ecr_readonly" {
  role       = aws_iam_role.eks_nodes.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_role_policy_attachment" "eks_ssm_core" {
  role       = aws_iam_role.eks_nodes.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "eks_cni_node" {
  count = var.attach_cni_policy_to_node_role ? 1 : 0

  role       = aws_iam_role.eks_nodes.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_role_policy_attachment" "eks_nodes_additional" {
  for_each = toset(var.additional_node_policy_arns)

  role       = aws_iam_role.eks_nodes.name
  policy_arn = each.value
}

# -----------------------------------------------------------------------------
# Optional EKS Cluster Access Roles (Admin & ReadOnly)
# Mapped to EKS Access Entries in the EKS module
# -----------------------------------------------------------------------------

data "aws_iam_policy_document" "eks_admin_assume" {
  count = var.create_eks_access_roles ? 1 : 0

  statement {
    sid     = "AllowAdminPrincipalAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = local.admin_principals
    }

    dynamic "condition" {
      for_each = var.require_mfa_for_access_roles ? [1] : []
      content {
        test     = "Bool"
        variable = "aws:MultiFactorAuthPresent"
        values   = ["true"]
      }
    }
  }
}

resource "aws_iam_role" "eks_admin" {
  count = var.create_eks_access_roles ? 1 : 0

  name                 = "${var.name_prefix}-eks-admin-role"
  assume_role_policy   = data.aws_iam_policy_document.eks_admin_assume[0].json
  permissions_boundary = var.permissions_boundary_arn

  tags = var.tags
}

data "aws_iam_policy_document" "eks_readonly_assume" {
  count = var.create_eks_access_roles ? 1 : 0

  statement {
    sid     = "AllowReadOnlyPrincipalAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = local.readonly_principals
    }

    dynamic "condition" {
      for_each = var.require_mfa_for_access_roles ? [1] : []
      content {
        test     = "Bool"
        variable = "aws:MultiFactorAuthPresent"
        values   = ["true"]
      }
    }
  }
}

resource "aws_iam_role" "eks_readonly" {
  count = var.create_eks_access_roles ? 1 : 0

  name                 = "${var.name_prefix}-eks-readonly-role"
  assume_role_policy   = data.aws_iam_policy_document.eks_readonly_assume[0].json
  permissions_boundary = var.permissions_boundary_arn

  tags = var.tags
}

data "aws_iam_policy_document" "eks_describe_cluster" {
  count = var.create_eks_access_roles ? 1 : 0

  statement {
    sid    = "AllowDescribeTargetEKSCluster"
    effect = "Allow"
    actions = [
      "eks:DescribeCluster",
      "eks:AccessKubernetesApi"
    ]
    resources = [
      "arn:${local.partition}:eks:${local.region}:${local.account_id}:cluster/${var.cluster_name}"
    ]
  }

  statement {
    sid       = "AllowListEKSClusters"
    effect    = "Allow"
    actions   = ["eks:ListClusters"]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "eks_describe_cluster" {
  count = var.create_eks_access_roles ? 1 : 0

  name        = "${var.name_prefix}-eks-describe-cluster"
  description = "Least-privilege policy allowing kubectl kubeconfig generation and API access for ${var.cluster_name}."
  policy      = data.aws_iam_policy_document.eks_describe_cluster[0].json

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "eks_admin_describe" {
  count = var.create_eks_access_roles ? 1 : 0

  role       = aws_iam_role.eks_admin[0].name
  policy_arn = aws_iam_policy.eks_describe_cluster[0].arn
}

resource "aws_iam_role_policy_attachment" "eks_readonly_describe" {
  count = var.create_eks_access_roles ? 1 : 0

  role       = aws_iam_role.eks_readonly[0].name
  policy_arn = aws_iam_policy.eks_describe_cluster[0].arn
}
