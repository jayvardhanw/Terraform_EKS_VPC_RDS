locals {
  name_prefix  = "${var.project_name}-${var.environment}"
  cluster_name = coalesce(var.cluster_name, "${local.name_prefix}-eks")
}

# -----------------------------------------------------------------------------
# 1. VPC & Networking Module
# -----------------------------------------------------------------------------

module "vpc" {
  source = "./modules/vpc"

  name_prefix                = local.name_prefix
  cluster_name               = local.cluster_name
  vpc_cidr                   = var.vpc_cidr
  az_count                   = var.az_count
  availability_zones         = var.availability_zones
  public_subnet_cidrs        = var.public_subnet_cidrs
  private_subnet_cidrs       = var.private_subnet_cidrs
  single_nat_gateway         = var.single_nat_gateway
  enable_flow_logs           = var.enable_flow_logs
  flow_logs_retention_days   = var.flow_logs_retention_days
  enable_s3_gateway_endpoint = var.enable_s3_gateway_endpoint
  interface_endpoints        = var.interface_endpoints
}

# -----------------------------------------------------------------------------
# 2. IAM Roles & Permissions Module
# -----------------------------------------------------------------------------

module "iam" {
  source = "./modules/iam"

  name_prefix                     = local.name_prefix
  cluster_name                    = local.cluster_name
  attach_cni_policy_to_node_role  = var.attach_cni_policy_to_node_role
  additional_node_policy_arns     = var.additional_node_policy_arns
  permissions_boundary_arn        = var.permissions_boundary_arn
  create_eks_access_roles         = var.create_eks_access_roles
  require_mfa_for_access_roles    = var.require_mfa_for_access_roles
  admin_trusted_principal_arns    = var.admin_trusted_principal_arns
  readonly_trusted_principal_arns = var.readonly_trusted_principal_arns
}

# -----------------------------------------------------------------------------
# 3. EKS Cluster, Managed Node Groups, IRSA & Add-ons Module
# -----------------------------------------------------------------------------

module "eks" {
  source = "./modules/eks"

  cluster_name                                = local.cluster_name
  cluster_version                             = var.cluster_version
  vpc_id                                      = module.vpc.vpc_id
  vpc_cidr_block                              = module.vpc.vpc_cidr_block
  private_subnet_ids                          = module.vpc.private_subnet_ids
  cluster_role_arn                            = module.iam.cluster_role_arn
  node_role_arn                               = module.iam.node_role_arn
  endpoint_private_access                     = var.endpoint_private_access
  endpoint_public_access                      = var.endpoint_public_access
  public_access_cidrs                         = var.public_access_cidrs
  authentication_mode                         = var.authentication_mode
  bootstrap_cluster_creator_admin_permissions = var.bootstrap_cluster_creator_admin_permissions
  enabled_cluster_log_types                   = var.enabled_cluster_log_types
  cluster_log_retention_days                  = var.cluster_log_retention_days
  kms_deletion_window_in_days                 = var.kms_deletion_window_in_days
  node_groups                                 = var.node_groups

  cluster_admin_role_arns = merge(
    var.cluster_admin_role_arns,
    var.create_eks_access_roles ? { managed_admin = module.iam.eks_admin_role_arn } : {}
  )

  cluster_readonly_role_arns = merge(
    var.cluster_readonly_role_arns,
    var.create_eks_access_roles ? { managed_readonly = module.iam.eks_readonly_role_arn } : {}
  )

  permissions_boundary_arn                 = var.permissions_boundary_arn
  enable_aws_load_balancer_controller_irsa = var.enable_aws_load_balancer_controller_irsa
  enable_cluster_autoscaler_irsa           = var.enable_cluster_autoscaler_irsa
  enable_pod_identity_agent                = var.enable_pod_identity_agent
  addon_versions                           = var.addon_versions
}

# -----------------------------------------------------------------------------
# 4. RDS Instances Module (Private Subnets + EKS Pod Access)
# -----------------------------------------------------------------------------

module "rds" {
  source = "./modules/rds"

  name_prefix        = local.name_prefix
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids

  allowed_security_groups = {
    eks_nodes   = module.eks.node_security_group_id
    eks_cluster = module.eks.cluster_security_group_id
  }

  allowed_cidr_blocks           = var.rds_allowed_cidr_blocks
  rds_instances                 = var.rds_instances
  kms_deletion_window_in_days   = var.kms_deletion_window_in_days
  oidc_provider_arn             = module.eks.oidc_provider_arn
  oidc_issuer_url               = module.eks.oidc_issuer_url
  create_pod_rds_irsa_role      = var.create_pod_rds_irsa_role
  pod_service_account_namespace = var.rds_pod_service_account_namespace
  pod_service_account_name      = var.rds_pod_service_account_name
  permissions_boundary_arn      = var.permissions_boundary_arn
}
