variable "cluster_name" {
  description = "Name of the EKS cluster."
  type        = string

  validation {
    condition     = can(regex("^[0-9A-Za-z][A-Za-z0-9-_]{0,99}$", var.cluster_name))
    error_message = "cluster_name must be 1-100 characters, starting with alphanumeric and containing only alphanumeric, '-', or '_'."
  }
}

variable "cluster_version" {
  description = "Kubernetes minor version for the EKS control plane (e.g., 1.31)."
  type        = string
  default     = "1.31"

  validation {
    condition     = can(regex("^1\\.[2-9][0-9]$", var.cluster_version))
    error_message = "cluster_version must be a valid Kubernetes minor version (e.g., 1.30, 1.31)."
  }
}

variable "vpc_id" {
  description = "ID of the VPC where the EKS cluster will be deployed."
  type        = string
}

variable "vpc_cidr_block" {
  description = "CIDR block of the VPC for internal security group rules."
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for EKS control plane ENIs and managed node groups."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "At least 2 private subnets in distinct Availability Zones are required for EKS."
  }
}

variable "cluster_role_arn" {
  description = "ARN of the IAM role for the EKS cluster control plane."
  type        = string
}

variable "node_role_arn" {
  description = "ARN of the IAM role for EKS managed node groups."
  type        = string
}

variable "endpoint_private_access" {
  description = "Enable the private Kubernetes API server endpoint inside the VPC."
  type        = bool
  default     = true
}

variable "endpoint_public_access" {
  description = "Enable the public Kubernetes API server endpoint. Keep false in production when using VPN/bastion."
  type        = bool
  default     = false
}

variable "public_access_cidrs" {
  description = "List of CIDR blocks allowed to reach the public Kubernetes API endpoint when endpoint_public_access is true."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.public_access_cidrs : can(cidrhost(c, 0))])
    error_message = "All entries in public_access_cidrs must be valid IPv4 CIDR blocks."
  }
}

variable "authentication_mode" {
  description = "EKS authentication mode: API or API_AND_CONFIG_MAP."
  type        = string
  default     = "API"

  validation {
    condition     = contains(["API", "API_AND_CONFIG_MAP"], var.authentication_mode)
    error_message = "authentication_mode must be API or API_AND_CONFIG_MAP."
  }
}

variable "bootstrap_cluster_creator_admin_permissions" {
  description = "Grant cluster-admin permissions to the IAM principal that creates the cluster."
  type        = bool
  default     = true
}

variable "enabled_cluster_log_types" {
  description = "Control plane log types to send to CloudWatch Logs."
  type        = list(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
}

variable "cluster_log_retention_days" {
  description = "CloudWatch log retention in days for EKS control plane logs."
  type        = number
  default     = 90

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.cluster_log_retention_days)
    error_message = "cluster_log_retention_days must be a valid CloudWatch Logs retention value."
  }
}

variable "kms_deletion_window_in_days" {
  description = "Waiting period before KMS key deletion (7-30 days)."
  type        = number
  default     = 30

  validation {
    condition     = var.kms_deletion_window_in_days >= 7 && var.kms_deletion_window_in_days <= 30
    error_message = "kms_deletion_window_in_days must be between 7 and 30."
  }
}

variable "node_groups" {
  description = "Map of EKS managed node group configurations."
  type = map(object({
    instance_types             = list(string)
    capacity_type              = optional(string, "ON_DEMAND")
    ami_type                   = optional(string, "AL2023_x86_64_STANDARD")
    desired_size               = number
    min_size                   = number
    max_size                   = number
    disk_size_gb               = optional(number, 50)
    max_unavailable_percentage = optional(number, 33)
    labels                     = optional(map(string), {})
    taints = optional(list(object({
      key    = string
      value  = optional(string)
      effect = string
    })), [])
  }))
  default = {
    general = {
      instance_types = ["t3.medium"]
      capacity_type  = "ON_DEMAND"
      desired_size   = 2
      min_size       = 2
      max_size       = 4
      disk_size_gb   = 50
    }
  }
}

variable "cluster_admin_role_arns" {
  description = "Map of logical identifiers to IAM principal ARNs granted AmazonEKSClusterAdminPolicy via EKS Access Entries."
  type        = map(string)
  default     = {}
}

variable "cluster_readonly_role_arns" {
  description = "Map of logical identifiers to IAM principal ARNs granted AmazonEKSViewPolicy via EKS Access Entries."
  type        = map(string)
  default     = {}
}

variable "permissions_boundary_arn" {
  description = "Optional IAM permissions boundary ARN applied to IRSA roles created by this module."
  type        = string
  default     = null
}

variable "enable_aws_load_balancer_controller_irsa" {
  description = "Create an IRSA IAM role for AWS Load Balancer Controller."
  type        = bool
  default     = true
}

variable "enable_cluster_autoscaler_irsa" {
  description = "Create an IRSA IAM role for Kubernetes Cluster Autoscaler."
  type        = bool
  default     = true
}

variable "enable_pod_identity_agent" {
  description = "Install the Amazon EKS Pod Identity Agent managed add-on."
  type        = bool
  default     = true
}

variable "addon_versions" {
  description = "Optional map of EKS add-on version overrides (keys: vpc-cni, coredns, kube-proxy, aws-ebs-csi-driver, eks-pod-identity-agent)."
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Additional tags applied to EKS resources."
  type        = map(string)
  default     = {}
}
