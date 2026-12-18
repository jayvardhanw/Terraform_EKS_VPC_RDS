variable "name_prefix" {
  description = "Prefix used for naming RDS resources."
  type        = string

  validation {
    condition     = length(trimspace(var.name_prefix)) > 0
    error_message = "name_prefix must be a non-empty string."
  }
}

variable "vpc_id" {
  description = "ID of the VPC where RDS instances and their security group will be deployed."
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs across at least 2 Availability Zones for the RDS DB subnet group."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "At least 2 private subnets in distinct Availability Zones are required for an RDS DB subnet group."
  }
}

variable "allowed_security_groups" {
  description = "Map of logical names to security group IDs allowed to connect to RDS instances (e.g., EKS nodes and cluster security groups)."
  type        = map(string)
  default     = {}
}

variable "allowed_cidr_blocks" {
  description = "Optional list of IPv4 CIDR blocks allowed to connect to RDS instances (e.g., VPN CIDR). Keep empty to allow EKS security groups only."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.allowed_cidr_blocks : can(cidrhost(c, 0))])
    error_message = "All entries in allowed_cidr_blocks must be valid IPv4 CIDR blocks."
  }
}

variable "rds_instances" {
  description = "Map of RDS database instances to provision inside the private subnets."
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

  validation {
    condition     = alltrue([for k, v in var.rds_instances : can(regex("^[a-z][a-z0-9-]{0,30}$", k))])
    error_message = "Each key in rds_instances must start with a lowercase letter and contain only lowercase letters, numbers, and hyphens."
  }

  validation {
    condition     = alltrue([for _, v in var.rds_instances : contains(["postgres", "mysql", "mariadb"], v.engine)])
    error_message = "RDS engine must be one of: postgres, mysql, mariadb."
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

variable "oidc_provider_arn" {
  description = "Optional EKS OIDC provider ARN for creating an IRSA role allowing EKS pods to access RDS via IAM DB auth and Secrets Manager."
  type        = string
  default     = null
}

variable "oidc_issuer_url" {
  description = "Optional EKS OIDC issuer URL (https://...) used for the pod IRSA trust policy."
  type        = string
  default     = null
}

variable "create_pod_rds_irsa_role" {
  description = "Create an IRSA IAM role for EKS application pods to authenticate to RDS via IAM DB auth and read RDS Secrets Manager secrets."
  type        = bool
  default     = true
}

variable "pod_service_account_namespace" {
  description = "Kubernetes namespace of the service account allowed to assume the RDS pod IRSA role."
  type        = string
  default     = "default"
}

variable "pod_service_account_name" {
  description = "Kubernetes service account name allowed to assume the RDS pod IRSA role."
  type        = string
  default     = "rds-client"
}

variable "permissions_boundary_arn" {
  description = "Optional IAM permissions boundary ARN applied to IAM roles created by this module."
  type        = string
  default     = null
}

variable "tags" {
  description = "Additional tags applied to RDS resources."
  type        = map(string)
  default     = {}
}
