aws_region   = "us-east-1"
project_name = "platform"
environment  = "dev"

# VPC: Cost-optimized single NAT Gateway across 2 AZs for dev
vpc_cidr                   = "10.10.0.0/16"
az_count                   = 2
single_nat_gateway         = true
enable_flow_logs           = true
flow_logs_retention_days   = 14
enable_s3_gateway_endpoint = true
interface_endpoints        = []

# EKS: Private endpoint enabled; replace public_access_cidrs with your VPN/office IP before enabling public access
cluster_version             = "1.31"
endpoint_private_access     = true
endpoint_public_access      = false
public_access_cidrs         = []
cluster_log_retention_days  = 14
kms_deletion_window_in_days = 7

# IAM
require_mfa_for_access_roles = false # Set true in staging/prod

node_groups = {
  general = {
    instance_types = ["t2.large"]
    capacity_type  = "ON_DEMAND"
    desired_size   = 2
    min_size       = 1
    max_size       = 4
    disk_size_gb   = 50
    labels = {
      workload = "general"
    }
  }
}

# RDS (private subnets only; accessible from EKS pods)
rds_instances = {
  app = {
    engine                              = "postgres"
    engine_version                      = "16.6"
    parameter_group_family              = "postgres16"
    instance_class                      = "db.t4g.micro"
    allocated_storage                   = 20
    max_allocated_storage               = 50
    multi_az                            = false
    backup_retention_period             = 7
    deletion_protection                 = false
    skip_final_snapshot                 = true
    iam_database_authentication_enabled = true
    performance_insights_enabled        = false
    log_retention_days                  = 14
  }
}

additional_tags = {
  CostCenter = "engineering-dev"
}
