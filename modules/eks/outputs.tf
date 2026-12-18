output "cluster_id" {
  description = "ID/Name of the EKS cluster."
  value       = aws_eks_cluster.this.id
}

output "cluster_arn" {
  description = "ARN of the EKS cluster."
  value       = aws_eks_cluster.this.arn
}

output "cluster_endpoint" {
  description = "Endpoint URL for the EKS Kubernetes API server."
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_certificate_authority_data" {
  description = "Base64-encoded certificate authority data required to communicate with the cluster."
  value       = aws_eks_cluster.this.certificate_authority[0].data
}

output "cluster_version" {
  description = "Kubernetes server version for the EKS cluster."
  value       = aws_eks_cluster.this.version
}

output "cluster_security_group_id" {
  description = "Primary EKS-managed cluster security group ID."
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "additional_cluster_security_group_id" {
  description = "Additional custom security group ID attached to the EKS control plane."
  value       = aws_security_group.cluster.id
}

output "node_security_group_id" {
  description = "Security group ID attached to EKS managed worker nodes."
  value       = aws_security_group.nodes.id
}

output "kms_key_arn" {
  description = "ARN of the KMS CMK encrypting EKS secrets, EBS volumes, and control plane logs."
  value       = aws_kms_key.eks.arn
}

output "oidc_provider_arn" {
  description = "ARN of the OIDC provider for IRSA."
  value       = aws_iam_openid_connect_provider.this.arn
}

output "oidc_issuer_url" {
  description = "OIDC issuer URL of the EKS cluster."
  value       = aws_eks_cluster.this.identity[0].oidc[0].issuer
}

output "node_group_arns" {
  description = "Map of managed node group names to their ARNs."
  value       = { for k, v in aws_eks_node_group.this : k => v.arn }
}

output "vpc_cni_irsa_role_arn" {
  description = "ARN of the IRSA IAM role for the Amazon VPC CNI add-on."
  value       = aws_iam_role.vpc_cni_irsa.arn
}

output "ebs_csi_irsa_role_arn" {
  description = "ARN of the IRSA IAM role for the Amazon EBS CSI driver add-on."
  value       = aws_iam_role.ebs_csi_irsa.arn
}

output "aws_load_balancer_controller_irsa_role_arn" {
  description = "ARN of the IRSA IAM role for AWS Load Balancer Controller, or null if disabled."
  value       = var.enable_aws_load_balancer_controller_irsa ? aws_iam_role.aws_lbc_irsa[0].arn : null
}

output "cluster_autoscaler_irsa_role_arn" {
  description = "ARN of the IRSA IAM role for Kubernetes Cluster Autoscaler, or null if disabled."
  value       = var.enable_cluster_autoscaler_irsa ? aws_iam_role.cluster_autoscaler_irsa[0].arn : null
}
