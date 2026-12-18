output "cluster_role_arn" {
  description = "ARN of the EKS cluster control plane IAM role."
  value       = aws_iam_role.eks_cluster.arn
}

output "cluster_role_name" {
  description = "Name of the EKS cluster control plane IAM role."
  value       = aws_iam_role.eks_cluster.name
}

output "node_role_arn" {
  description = "ARN of the EKS managed node group IAM role."
  value       = aws_iam_role.eks_nodes.arn
}

output "node_role_name" {
  description = "Name of the EKS managed node group IAM role."
  value       = aws_iam_role.eks_nodes.name
}

output "eks_admin_role_arn" {
  description = "ARN of the EKS cluster administrator IAM role, or null if disabled."
  value       = var.create_eks_access_roles ? aws_iam_role.eks_admin[0].arn : null
}

output "eks_readonly_role_arn" {
  description = "ARN of the EKS cluster read-only IAM role, or null if disabled."
  value       = var.create_eks_access_roles ? aws_iam_role.eks_readonly[0].arn : null
}
