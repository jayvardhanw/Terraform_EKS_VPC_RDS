aws_region   = "us-east-1"
project_name = "platform"
environment  = "prod"

# VPC: High-availability 3-AZ layout with dedicated NAT Gateway per AZ & private VPC Endpoints
vpc_cidr                   = "10.20.0.0/16"
az_count                   = 3
single_nat_gateway         = false
enable_flow_logs           = true
flow_logs_retention_days   = 90
enable_s3_gateway_endpoint = true
interface_endpoints        = ["ecr.api", "ecr.dkr", "sts", "logs", "ec2", "secretsmanager"]

# EKS: Private-only API endpoint (access via VPN/Direct Connect/bastion)
cluster_version             = "1.31"
endpoint_private_access     = true
endpoint_public_access      = false
public_access_cidrs         = []
cluster_log_retention_days  = 90
kms_deletion_window_in_days = 30

# IAM
require_mfa_for_access_roles = true
# Replace with specific IAM user/role/SSO ARNs in production:
# admin_trusted_principal_arns    = ["arn:aws:iam::123456789012:role/PlatformAdmins"]
# readonly_trusted_principal_arns = ["arn:aws:iam::123456789012:role/Developers"]

node_groups = {
  system = {
    instance_types = ["m6i.large"]
    capacity_type  = "ON_DEMAND"
    desired_size   = 3
    min_size       = 3
    max_size       = 6
    disk_size_gb   = 80
    labels = {
      workload = "system"
    }
    taints = [
      {
        key    = "CriticalAddonsOnly"
        value  = "true"
        effect = "NO_SCHEDULE"
      }
    ]
  }
  application = {
    instance_types = ["m6i.xlarge", "m6a.xlarge"]
    capacity_type  = "ON_DEMAND"
    desired_size   = 3
    min_size       = 3
    max_size       = 12
    disk_size_gb   = 100
    labels = {
      workload = "application"
    }
  }
}

# RDS (Multi-AZ in private subnets; accessible from EKS pods)
rds_instances = {
  app = {
    engine                              = "postgres"
    engine_version                      = "16.6"
    parameter_group_family              = "postgres16"
    instance_class                      = "db.m6g.large"
    allocated_storage                   = 100
    max_allocated_storage               = 500
    multi_az                            = true
    backup_retention_period             = 30
    deletion_protection                 = true
    skip_final_snapshot                 = false
    iam_database_authentication_enabled = true
    performance_insights_enabled        = true
    log_retention_days                  = 90
  }
}

additional_tags = {
  CostCenter = "engineering-prod"
  Compliance = "soc2"
}
