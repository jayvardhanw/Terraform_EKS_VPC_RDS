# -----------------------------------------------------------------------------
# VPC Outputs
# -----------------------------------------------------------------------------

output "vpc_id" {
  description = "ID of the created VPC."
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "List of public subnet IDs."
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "List of private subnet IDs."
  value       = module.vpc.private_subnet_ids
}

output "nat_public_ips" {
  description = "Elastic IPs assigned to NAT Gateways."
  value       = module.vpc.nat_public_ips
}

# -----------------------------------------------------------------------------
# IAM Outputs
# -----------------------------------------------------------------------------

output "eks_cluster_role_arn" {
  description = "ARN of the EKS cluster control plane IAM role."
  value       = module.iam.cluster_role_arn
}

output "eks_node_role_arn" {
  description = "ARN of the EKS managed node group IAM role."
  value       = module.iam.node_role_arn
}

output "eks_admin_role_arn" {
  description = "ARN of the EKS cluster administrator IAM role."
  value       = module.iam.eks_admin_role_arn
}

output "eks_readonly_role_arn" {
  description = "ARN of the EKS cluster read-only IAM role."
  value       = module.iam.eks_readonly_role_arn
}

# -----------------------------------------------------------------------------
# EKS Outputs
# -----------------------------------------------------------------------------

output "cluster_name" {
  description = "Name of the EKS cluster."
  value       = module.eks.cluster_id
}

output "cluster_endpoint" {
  description = "Endpoint URL for the EKS Kubernetes API server."
  value       = module.eks.cluster_endpoint
}

output "cluster_version" {
  description = "Kubernetes version of the EKS cluster."
  value       = module.eks.cluster_version
}

output "oidc_provider_arn" {
  description = "ARN of the OIDC provider for IRSA."
  value       = module.eks.oidc_provider_arn
}

output "vpc_cni_irsa_role_arn" {
  description = "ARN of the IRSA role for Amazon VPC CNI."
  value       = module.eks.vpc_cni_irsa_role_arn
}

output "ebs_csi_irsa_role_arn" {
  description = "ARN of the IRSA role for Amazon EBS CSI Driver."
  value       = module.eks.ebs_csi_irsa_role_arn
}

output "aws_load_balancer_controller_irsa_role_arn" {
  description = "ARN of the IRSA role for AWS Load Balancer Controller."
  value       = module.eks.aws_load_balancer_controller_irsa_role_arn
}

output "cluster_autoscaler_irsa_role_arn" {
  description = "ARN of the IRSA role for Kubernetes Cluster Autoscaler."
  value       = module.eks.cluster_autoscaler_irsa_role_arn
}

output "configure_kubectl_command" {
  description = "AWS CLI command to update local kubeconfig for this cluster."
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_id}"
}

# -----------------------------------------------------------------------------
# RDS Outputs
# -----------------------------------------------------------------------------

output "rds_security_group_id" {
  description = "Security group ID attached to the private RDS instances."
  value       = module.rds.rds_security_group_id
}

output "rds_subnet_group_name" {
  description = "Name of the private RDS DB subnet group."
  value       = module.rds.rds_subnet_group_name
}

output "rds_endpoints" {
  description = "Map of RDS instance keys to their private endpoint (host:port)."
  value       = module.rds.rds_endpoints
}

output "rds_master_user_secret_arns" {
  description = "Map of RDS instance keys to AWS Secrets Manager ARNs holding managed master credentials."
  value       = module.rds.rds_master_user_secret_arns
}

output "pod_rds_irsa_role_arn" {
  description = "ARN of the IRSA IAM role for EKS pods to access RDS."
  value       = module.rds.pod_rds_irsa_role_arn
}
