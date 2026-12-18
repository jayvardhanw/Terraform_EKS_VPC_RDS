variable "aws_region" {
  description = "AWS region in which to deploy the VPC and EKS platform."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project or platform identifier used in resource names and tags."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "project_name must contain only lowercase letters, numbers, and hyphens."
  }
}

variable "environment" {
  description = "Deployment environment name (e.g., dev, staging, prod)."
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "additional_tags" {
  description = "Additional tags applied to all resources via the AWS provider default_tags."
  type        = map(string)
  default     = {}
}

# -----------------------------------------------------------------------------
# VPC Variables
# -----------------------------------------------------------------------------

variable "vpc_cidr" {
  description = "IPv4 CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "az_count" {
  description = "Number of Availability Zones to use when availability_zones is not explicitly provided."
  type        = number
  default     = 3
}

variable "availability_zones" {
  description = "Optional explicit list of Availability Zones."
  type        = list(string)
  default     = []
}

variable "public_subnet_cidrs" {
  description = "Optional explicit public subnet CIDRs. Auto-calculated from vpc_cidr if empty."
  type        = list(string)
  default     = []
}

variable "private_subnet_cidrs" {
  description = "Optional explicit private subnet CIDRs. Auto-calculated from vpc_cidr if empty."
  type        = list(string)
  default     = []
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway (true for dev cost optimization, false for per-AZ HA in prod)."
  type        = bool
  default     = false
}

variable "enable_flow_logs" {
  description = "Enable VPC Flow Logs to a KMS-encrypted CloudWatch Log Group."
  type        = bool
  default     = true
}

variable "flow_logs_retention_days" {
  description = "CloudWatch log retention days for VPC Flow Logs."
  type        = number
  default     = 30
}

variable "enable_s3_gateway_endpoint" {
  description = "Provision an S3 Gateway VPC Endpoint."
  type        = bool
  default     = true
}

variable "interface_endpoints" {
  description = "AWS service short names for Interface VPC Endpoints (e.g., [\"ecr.api\", \"ecr.dkr\", \"sts\", \"logs\", \"ec2\"])."
  type        = list(string)
  default     = []
}

# -----------------------------------------------------------------------------
# IAM Variables
# -----------------------------------------------------------------------------

variable "attach_cni_policy_to_node_role" {
  description = "Attach AmazonEKS_CNI_Policy to the node role. Keep false when using IRSA for vpc-cni."
  type        = bool
  default     = false
}

variable "additional_node_policy_arns" {
  description = "Additional IAM policy ARNs attached to the EKS worker node IAM role."
  type        = list(string)
  default     = []
}

variable "permissions_boundary_arn" {
  description = "Optional IAM permissions boundary ARN applied to IAM roles."
  type        = string
  default     = null
}

variable "create_eks_access_roles" {
  description = "Create dedicated IAM roles for EKS admin and read-only access."
  type        = bool
  default     = true
}

variable "require_mfa_for_access_roles" {
  description = "Require MFA when assuming EKS admin or read-only IAM roles."
  type        = bool
  default     = true
}

variable "admin_trusted_principal_arns" {
  description = "IAM principal ARNs allowed to assume the created EKS admin role."
  type        = list(string)
  default     = []
}

variable "readonly_trusted_principal_arns" {
  description = "IAM principal ARNs allowed to assume the created EKS read-only role."
  type        = list(string)
  default     = []
}

# -----------------------------------------------------------------------------
# EKS Variables
# -----------------------------------------------------------------------------

variable "cluster_name" {
  description = "Optional override for the EKS cluster name. Defaults to <project_name>-<environment>-eks."
  type        = string
  default     = null
}

variable "cluster_version" {
  description = "Kubernetes minor version for the EKS cluster."
  type        = string
  default     = "1.31"
}

variable "endpoint_private_access" {
  description = "Enable the private Kubernetes API server endpoint."
  type        = bool
  default     = true
}

variable "endpoint_public_access" {
  description = "Enable the public Kubernetes API server endpoint."
  type        = bool
  default     = false
}

variable "public_access_cidrs" {
  description = "CIDR blocks allowed to access the public Kubernetes API endpoint when enabled."
  type        = list(string)
  default     = []
}

variable "authentication_mode" {
  description = "EKS cluster authentication mode (API or API_AND_CONFIG_MAP)."
  type        = string
  default     = "API"
}

variable "bootstrap_cluster_creator_admin_permissions" {
  description = "Grant cluster-admin permissions to the IAM principal creating the cluster."
  type        = bool
  default     = true
}

variable "enabled_cluster_log_types" {
  description = "EKS control plane log types enabled for CloudWatch."
  type        = list(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
}

variable "cluster_log_retention_days" {
  description = "CloudWatch log retention days for EKS control plane logs."
  type        = number
  default     = 90
}

variable "kms_deletion_window_in_days" {
  description = "KMS key deletion waiting window in days."
  type        = number
  default     = 30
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
  description = "Additional map of logical names to IAM principal ARNs granted EKS cluster-admin access."
  type        = map(string)
  default     = {}
}

variable "cluster_readonly_role_arns" {
  description = "Additional map of logical names to IAM principal ARNs granted EKS read-only access."
  type        = map(string)
  default     = {}
}

variable "enable_aws_load_balancer_controller_irsa" {
  description = "Provision an IRSA IAM role for AWS Load Balancer Controller."
  type        = bool
  default     = true
}

variable "enable_cluster_autoscaler_irsa" {
  description = "Provision an IRSA IAM role for Kubernetes Cluster Autoscaler."
  type        = bool
  default     = true
}

variable "enable_pod_identity_agent" {
  description = "Install the Amazon EKS Pod Identity Agent managed add-on."
  type        = bool
  default     = true
}

variable "addon_versions" {
  description = "Optional map of EKS managed add-on version overrides."
  type        = map(string)
  default     = {}
}

# -----------------------------------------------------------------------------
# RDS Variables
# -----------------------------------------------------------------------------

variable "rds_instances" {
  description = "Map of private RDS instances accessible from pods in the EKS cluster."
  type = map(object({
    engine                              = optional(string, "postgres")
    engine_version                      = optional(string, "16.6")
    parameter_group_family              = optional(string, "postgres16")
    instance_class                      = optional(string, "db.t4g.medium")
    allocated_storage                   = optional(number, 20)
    max_allocated_storage               = optional(number, 100)
    storage_type                        = optional(string, "gp3")
    db_name                             = optional(string)
    username                            = optional(string, "dbadmin")
    port                                = optional(number)
    multi_az                            = optional(bool, false)
    backup_retention_period             = optional(number, 7)
    deletion_protection                 = optional(bool, false)
    skip_final_snapshot                 = optional(bool, true)
    iam_database_authentication_enabled = optional(bool, true)
    monitoring_interval                 = optional(number, 60)
    performance_insights_enabled        = optional(bool, false)
    log_retention_days                  = optional(number, 30)
  }))
  default = {}
}

variable "rds_allowed_cidr_blocks" {
  description = "Optional IPv4 CIDR blocks allowed to connect to RDS instances in addition to EKS pods."
  type        = list(string)
  default     = []
}

variable "create_pod_rds_irsa_role" {
  description = "Create an IRSA IAM role allowing EKS pods to authenticate to RDS via IAM DB auth and read RDS secrets."
  type        = bool
  default     = true
}

variable "rds_pod_service_account_namespace" {
  description = "Kubernetes namespace of the service account allowed to assume the RDS pod IRSA role."
  type        = string
  default     = "default"
}

variable "rds_pod_service_account_name" {
  description = "Kubernetes service account name allowed to assume the RDS pod IRSA role."
  type        = string
  default     = "rds-client"
}
