variable "name_prefix" {
  description = "Prefix used for naming IAM roles and policies."
  type        = string

  validation {
    condition     = length(trimspace(var.name_prefix)) > 0
    error_message = "name_prefix must be a non-empty string."
  }
}

variable "cluster_name" {
  description = "EKS cluster name used to scope EKS describe permissions on access roles."
  type        = string

  validation {
    condition     = length(trimspace(var.cluster_name)) > 0
    error_message = "cluster_name must be a non-empty string."
  }
}

variable "attach_cni_policy_to_node_role" {
  description = "Attach AmazonEKS_CNI_Policy directly to the node IAM role. Keep false when using IRSA for vpc-cni (recommended)."
  type        = bool
  default     = false
}

variable "additional_node_policy_arns" {
  description = "Additional IAM policy ARNs to attach to the EKS worker node IAM role."
  type        = list(string)
  default     = []
}

variable "permissions_boundary_arn" {
  description = "Optional IAM permissions boundary ARN applied to IAM roles created by this module."
  type        = string
  default     = null
}

variable "create_eks_access_roles" {
  description = "Create dedicated IAM roles for EKS cluster administrators and read-only viewers."
  type        = bool
  default     = true
}

variable "require_mfa_for_access_roles" {
  description = "Require MFA (aws:MultiFactorAuthPresent = true) when assuming EKS admin/readonly IAM roles."
  type        = bool
  default     = true
}

variable "admin_trusted_principal_arns" {
  description = "List of IAM principal ARNs allowed to assume the EKS admin role. Defaults to the current AWS account root when empty."
  type        = list(string)
  default     = []
}

variable "readonly_trusted_principal_arns" {
  description = "List of IAM principal ARNs allowed to assume the EKS read-only role. Defaults to the current AWS account root when empty."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Additional tags applied to IAM resources."
  type        = map(string)
  default     = {}
}
