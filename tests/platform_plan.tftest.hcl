mock_provider "aws" {}
mock_provider "tls" {}

override_data {
  target = module.vpc.data.aws_availability_zones.available
  values = {
    names = ["us-east-1a", "us-east-1b", "us-east-1c"]
  }
}

override_data {
  target = module.vpc.data.aws_caller_identity.current
  values = {
    account_id = "123456789012"
  }
}

override_data {
  target = module.vpc.data.aws_region.current
  values = {
    region = "us-east-1"
  }
}

override_data {
  target = module.vpc.data.aws_iam_policy_document.flow_logs_kms[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"kms:*\",\"Resource\":\"*\"}]}"
  }
}

override_data {
  target = module.vpc.data.aws_iam_policy_document.flow_logs_assume[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"sts:AssumeRole\",\"Principal\":{\"Service\":\"vpc-flow-logs.amazonaws.com\"}}]}"
  }
}

override_data {
  target = module.vpc.data.aws_iam_policy_document.flow_logs_policy[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"logs:PutLogEvents\",\"Resource\":\"*\"}]}"
  }
}

override_data {
  target = module.iam.data.aws_caller_identity.current
  values = {
    account_id = "123456789012"
  }
}

override_data {
  target = module.iam.data.aws_partition.current
  values = {
    partition = "aws"
  }
}

override_data {
  target = module.iam.data.aws_region.current
  values = {
    region = "us-east-1"
  }
}

override_data {
  target = module.iam.data.aws_iam_policy_document.eks_cluster_assume
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"sts:AssumeRole\",\"Principal\":{\"Service\":\"eks.amazonaws.com\"}}]}"
  }
}

override_data {
  target = module.iam.data.aws_iam_policy_document.eks_nodes_assume
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"sts:AssumeRole\",\"Principal\":{\"Service\":\"ec2.amazonaws.com\"}}]}"
  }
}

override_data {
  target = module.iam.data.aws_iam_policy_document.eks_admin_assume[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"sts:AssumeRole\",\"Principal\":{\"AWS\":\"arn:aws:iam::123456789012:root\"}}]}"
  }
}

override_data {
  target = module.iam.data.aws_iam_policy_document.eks_readonly_assume[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"sts:AssumeRole\",\"Principal\":{\"AWS\":\"arn:aws:iam::123456789012:root\"}}]}"
  }
}

override_data {
  target = module.iam.data.aws_iam_policy_document.eks_describe_cluster[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"eks:DescribeCluster\",\"Resource\":\"*\"}]}"
  }
}

override_data {
  target = module.eks.data.aws_caller_identity.current
  values = {
    account_id = "123456789012"
  }
}

override_data {
  target = module.eks.data.aws_partition.current
  values = {
    partition = "aws"
  }
}

override_data {
  target = module.eks.data.aws_region.current
  values = {
    region = "us-east-1"
  }
}

override_data {
  target = module.eks.data.tls_certificate.oidc
  values = {
    certificates = [
      {
        sha1_fingerprint = "9e99a48a9960b14926bb7f3b02e22da2b0ab7280"
      }
    ]
  }
}

override_data {
  target = module.eks.data.aws_iam_policy_document.eks_kms
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"kms:*\",\"Resource\":\"*\"}]}"
  }
}

override_data {
  target = module.eks.data.aws_iam_policy_document.vpc_cni_assume
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"sts:AssumeRoleWithWebIdentity\",\"Principal\":{\"Federated\":\"arn:aws:iam::123456789012:oidc-provider/example\"}}]}"
  }
}

override_data {
  target = module.eks.data.aws_iam_policy_document.ebs_csi_assume
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"sts:AssumeRoleWithWebIdentity\",\"Principal\":{\"Federated\":\"arn:aws:iam::123456789012:oidc-provider/example\"}}]}"
  }
}

override_data {
  target = module.eks.data.aws_iam_policy_document.ebs_csi_kms
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"kms:DescribeKey\",\"Resource\":\"*\"}]}"
  }
}

override_data {
  target = module.eks.data.aws_iam_policy_document.aws_lbc_assume[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"sts:AssumeRoleWithWebIdentity\",\"Principal\":{\"Federated\":\"arn:aws:iam::123456789012:oidc-provider/example\"}}]}"
  }
}

override_data {
  target = module.eks.data.aws_iam_policy_document.aws_lbc[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"ec2:DescribeVpcs\",\"Resource\":\"*\"}]}"
  }
}

override_data {
  target = module.eks.data.aws_iam_policy_document.cluster_autoscaler_assume[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"sts:AssumeRoleWithWebIdentity\",\"Principal\":{\"Federated\":\"arn:aws:iam::123456789012:oidc-provider/example\"}}]}"
  }
}

override_data {
  target = module.eks.data.aws_iam_policy_document.cluster_autoscaler[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"autoscaling:DescribeAutoScalingGroups\",\"Resource\":\"*\"}]}"
  }
}

override_data {
  target = module.rds.data.aws_caller_identity.current
  values = {
    account_id = "123456789012"
  }
}

override_data {
  target = module.rds.data.aws_partition.current
  values = {
    partition = "aws"
  }
}

override_data {
  target = module.rds.data.aws_region.current
  values = {
    region = "us-east-1"
  }
}

override_data {
  target = module.rds.data.aws_iam_policy_document.rds_kms[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"kms:*\",\"Resource\":\"*\"}]}"
  }
}

override_data {
  target = module.rds.data.aws_iam_policy_document.rds_monitoring_assume[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"sts:AssumeRole\",\"Principal\":{\"Service\":\"monitoring.rds.amazonaws.com\"}}]}"
  }
}

override_data {
  target = module.rds.data.aws_iam_policy_document.pod_rds_assume[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"sts:AssumeRoleWithWebIdentity\",\"Principal\":{\"Federated\":\"arn:aws:iam::123456789012:oidc-provider/example\"}}]}"
  }
}

override_data {
  target = module.rds.data.aws_iam_policy_document.pod_rds_access[0]
  values = {
    json = "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"rds-db:connect\",\"Resource\":\"*\"}]}"
  }
}

run "dev_plan" {
  command = plan

  variables {
    aws_region                   = "us-east-1"
    project_name                 = "platform"
    environment                  = "dev"
    vpc_cidr                     = "10.10.0.0/16"
    az_count                     = 2
    single_nat_gateway           = true
    enable_flow_logs             = true
    flow_logs_retention_days     = 14
    enable_s3_gateway_endpoint   = true
    interface_endpoints          = []
    cluster_version              = "1.31"
    endpoint_private_access      = true
    endpoint_public_access       = false
    public_access_cidrs          = []
    cluster_log_retention_days   = 14
    kms_deletion_window_in_days  = 7
    require_mfa_for_access_roles = false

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

    rds_instances = {
      app = {
        engine                       = "postgres"
        engine_version               = "16.6"
        parameter_group_family       = "postgres16"
        instance_class               = "db.t4g.micro"
        performance_insights_enabled = false
        log_retention_days           = 14
      }
    }
  }

  assert {
    condition     = length(module.vpc.private_subnet_ids) == 2
    error_message = "Dev should provision 2 private subnets."
  }

  assert {
    condition     = length(module.vpc.nat_gateway_ids) == 1
    error_message = "Dev should provision a single NAT gateway."
  }

  assert {
    condition     = module.vpc.availability_zones == tolist(["us-east-1a", "us-east-1b"])
    error_message = "Dev should span 2 Availability Zones."
  }

  assert {
    condition     = length(module.eks.node_group_arns) == 1
    error_message = "Dev should configure 1 managed node group."
  }

  assert {
    condition     = length(module.rds.rds_endpoints) == 1
    error_message = "Dev should configure 1 private RDS instance."
  }
}

run "prod_plan" {
  command = plan

  variables {
    aws_region                   = "us-east-1"
    project_name                 = "platform"
    environment                  = "prod"
    vpc_cidr                     = "10.20.0.0/16"
    az_count                     = 3
    single_nat_gateway           = false
    enable_flow_logs             = true
    flow_logs_retention_days     = 90
    enable_s3_gateway_endpoint   = true
    interface_endpoints          = ["ecr.api", "ecr.dkr", "sts", "logs", "ec2", "secretsmanager"]
    cluster_version              = "1.31"
    endpoint_private_access      = true
    endpoint_public_access       = false
    public_access_cidrs          = []
    cluster_log_retention_days   = 90
    kms_deletion_window_in_days  = 30
    require_mfa_for_access_roles = true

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

    rds_instances = {
      app = {
        engine                       = "postgres"
        engine_version               = "16.6"
        parameter_group_family       = "postgres16"
        instance_class               = "db.m6g.large"
        allocated_storage            = 100
        max_allocated_storage        = 500
        multi_az                     = true
        backup_retention_period      = 30
        deletion_protection          = true
        skip_final_snapshot          = false
        performance_insights_enabled = true
        log_retention_days           = 90
      }
    }
  }

  assert {
    condition     = length(module.vpc.private_subnet_ids) == 3
    error_message = "Prod should provision 3 private subnets."
  }

  assert {
    condition     = length(module.vpc.nat_gateway_ids) == 3
    error_message = "Prod should provision 3 NAT gateways (one per AZ)."
  }

  assert {
    condition     = length(module.eks.node_group_arns) == 2
    error_message = "Prod should configure 2 managed node groups."
  }

  assert {
    condition     = length(module.rds.rds_endpoints) == 1
    error_message = "Prod should configure 1 Multi-AZ RDS instance."
  }
}

run "invalid_environment_rejected" {
  command = plan

  variables {
    aws_region   = "us-east-1"
    project_name = "platform"
    environment  = "invalid-env"
  }

  expect_failures = [
    var.environment
  ]
}

run "invalid_project_name_rejected" {
  command = plan

  variables {
    aws_region   = "us-east-1"
    project_name = "Invalid_Project!"
    environment  = "dev"
  }

  expect_failures = [
    var.project_name
  ]
}
