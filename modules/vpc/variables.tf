variable "name_prefix" {
  description = "Prefix used for naming VPC resources."
  type        = string

  validation {
    condition     = length(trimspace(var.name_prefix)) > 0
    error_message = "name_prefix must be a non-empty string."
  }
}

variable "cluster_name" {
  description = "EKS cluster name used to apply required Kubernetes subnet discovery tags."
  type        = string

  validation {
    condition     = length(trimspace(var.cluster_name)) > 0
    error_message = "cluster_name must be a non-empty string."
  }
}

variable "vpc_cidr" {
  description = "IPv4 CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid IPv4 CIDR block (e.g., 10.0.0.0/16)."
  }
}

variable "az_count" {
  description = "Number of Availability Zones to span when availability_zones is not explicitly set."
  type        = number
  default     = 3

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 4
    error_message = "az_count must be between 2 and 4 for high availability."
  }
}

variable "availability_zones" {
  description = "Optional explicit list of Availability Zones. When empty, az_count available AZs are selected automatically."
  type        = list(string)
  default     = []
}

variable "public_subnet_cidrs" {
  description = "Optional explicit list of public subnet CIDRs. Calculated automatically from vpc_cidr if empty."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.public_subnet_cidrs : can(cidrhost(c, 0))])
    error_message = "All entries in public_subnet_cidrs must be valid IPv4 CIDR blocks."
  }
}

variable "private_subnet_cidrs" {
  description = "Optional explicit list of private subnet CIDRs. Calculated automatically from vpc_cidr if empty."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.private_subnet_cidrs : can(cidrhost(c, 0))])
    error_message = "All entries in private_subnet_cidrs must be valid IPv4 CIDR blocks."
  }
}

variable "single_nat_gateway" {
  description = "Provision a single shared NAT Gateway (cost-optimized for non-prod) instead of one per Availability Zone."
  type        = bool
  default     = false
}

variable "enable_flow_logs" {
  description = "Enable VPC Flow Logs to a KMS-encrypted CloudWatch Log Group."
  type        = bool
  default     = true
}

variable "flow_logs_retention_days" {
  description = "Retention period in days for VPC Flow Logs in CloudWatch."
  type        = number
  default     = 30

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.flow_logs_retention_days)
    error_message = "flow_logs_retention_days must be a valid CloudWatch Logs retention value."
  }
}

variable "enable_s3_gateway_endpoint" {
  description = "Provision a Gateway VPC Endpoint for Amazon S3 to keep ECR layer pulls and S3 traffic off NAT Gateways."
  type        = bool
  default     = true
}

variable "interface_endpoints" {
  description = "List of AWS service short names for Interface VPC Endpoints (e.g., ecr.api, ecr.dkr, sts, logs, ec2)."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Additional tags applied to VPC resources."
  type        = map(string)
  default     = {}
}
