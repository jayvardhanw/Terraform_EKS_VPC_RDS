data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

data "aws_region" "current" {}

locals {
  partition  = data.aws_partition.current.partition
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.region

  has_rds_instances = length(var.rds_instances) > 0

  default_ports = {
    postgres = 5432
    mysql    = 3306
    mariadb  = 3306
  }

  default_logs = {
    postgres = ["postgresql", "upgrade"]
    mysql    = ["error", "general", "slowquery"]
    mariadb  = ["error", "general", "slowquery"]
  }

  instances = {
    for k, v in var.rds_instances : k => merge(v, {
      identifier     = "${var.name_prefix}-${k}"
      effective_port = coalesce(v.port, local.default_ports[v.engine])
      effective_db   = coalesce(v.db_name, replace(k, "-", "_"))
      log_exports    = local.default_logs[v.engine]
    })
  }

  sg_ingress_rules = merge([
    for inst_key, inst in local.instances : {
      for sg_key, sg_id in var.allowed_security_groups : "${inst_key}-${sg_key}" => {
        inst_key = inst_key
        port     = inst.effective_port
        sg_key   = sg_key
        sg_id    = sg_id
      }
    }
  ]...)

  cidr_ingress_rules = merge([
    for inst_key, inst in local.instances : {
      for idx, cidr in var.allowed_cidr_blocks : "${inst_key}-cidr-${idx}" => {
        inst_key = inst_key
        port     = inst.effective_port
        cidr     = cidr
      }
    }
  ]...)

  log_groups = merge([
    for inst_key, inst in local.instances : {
      for log_type in inst.log_exports : "${inst_key}-${log_type}" => {
        identifier     = inst.identifier
        log_type       = log_type
        retention_days = inst.log_retention_days
      }
    }
  ]...)

  any_enhanced_monitoring = anytrue([for _, v in local.instances : v.monitoring_interval > 0])
  oidc_provider_host      = try(replace(var.oidc_issuer_url, "https://", ""), "")
  create_irsa             = local.has_rds_instances && var.create_pod_rds_irsa_role
}

# -----------------------------------------------------------------------------
# KMS Key for RDS Storage, Secrets Manager Password, Performance Insights & Logs
# -----------------------------------------------------------------------------

data "aws_iam_policy_document" "rds_kms" {
  count = local.has_rds_instances ? 1 : 0

  statement {
    sid       = "EnableRootAccountPermissions"
    effect    = "Allow"
    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["arn:${local.partition}:iam::${local.account_id}:root"]
    }
  }

  statement {
    sid    = "AllowCloudWatchLogsEncryption"
    effect = "Allow"
    actions = [
      "kms:Encrypt*",
      "kms:Decrypt*",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:Describe*"
    ]
    resources = ["*"]

    principals {
      type        = "Service"
      identifiers = ["logs.${local.region}.amazonaws.com"]
    }

    condition {
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:${local.partition}:logs:${local.region}:${local.account_id}:log-group:/aws/rds/instance/${var.name_prefix}-*"]
    }
  }
}

resource "aws_kms_key" "rds" {
  count = local.has_rds_instances ? 1 : 0

  description             = "KMS CMK for ${var.name_prefix} RDS storage, secrets, Performance Insights, and logs"
  deletion_window_in_days = var.kms_deletion_window_in_days
  enable_key_rotation     = true
  policy                  = data.aws_iam_policy_document.rds_kms[0].json

  tags = merge(
    var.tags,
    {
      Name = "${var.name_prefix}-rds-kms"
    }
  )
}

resource "aws_kms_alias" "rds" {
  count = local.has_rds_instances ? 1 : 0

  name          = "alias/${var.name_prefix}-rds"
  target_key_id = aws_kms_key.rds[0].key_id
}

# -----------------------------------------------------------------------------
# Private DB Subnet Group & Least-Privilege Security Group (EKS Pods -> RDS)
# -----------------------------------------------------------------------------

resource "aws_db_subnet_group" "this" {
  count = local.has_rds_instances ? 1 : 0

  name        = "${var.name_prefix}-rds-subnet-group"
  description = "Private subnets for ${var.name_prefix} RDS instances."
  subnet_ids  = var.private_subnet_ids

  tags = merge(
    var.tags,
    {
      Name = "${var.name_prefix}-rds-subnet-group"
    }
  )
}

resource "aws_security_group" "rds" {
  count = local.has_rds_instances ? 1 : 0

  name        = "${var.name_prefix}-rds-sg"
  description = "Restrict RDS access exclusively to authorized EKS security groups and approved CIDRs."
  vpc_id      = var.vpc_id

  tags = merge(
    var.tags,
    {
      Name = "${var.name_prefix}-rds-sg"
    }
  )
}

resource "aws_vpc_security_group_ingress_rule" "from_eks_sgs" {
  for_each = local.sg_ingress_rules

  security_group_id            = aws_security_group.rds[0].id
  description                  = "Allow ${each.value.sg_key} access to RDS ${each.value.inst_key} on port ${each.value.port}."
  from_port                    = each.value.port
  to_port                      = each.value.port
  ip_protocol                  = "tcp"
  referenced_security_group_id = each.value.sg_id
}

resource "aws_vpc_security_group_ingress_rule" "from_cidrs" {
  for_each = local.cidr_ingress_rules

  security_group_id = aws_security_group.rds[0].id
  description       = "Allow CIDR ${each.value.cidr} access to RDS ${each.value.inst_key} on port ${each.value.port}."
  from_port         = each.value.port
  to_port           = each.value.port
  ip_protocol       = "tcp"
  cidr_ipv4         = each.value.cidr
}

# -----------------------------------------------------------------------------
# Enhanced Monitoring IAM Role & KMS-Encrypted CloudWatch Log Groups
# -----------------------------------------------------------------------------

data "aws_iam_policy_document" "rds_monitoring_assume" {
  count = local.any_enhanced_monitoring ? 1 : 0

  statement {
    sid     = "AllowRDSMonitoringAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["monitoring.rds.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }
  }
}

resource "aws_iam_role" "rds_monitoring" {
  count = local.any_enhanced_monitoring ? 1 : 0

  name                 = "${var.name_prefix}-rds-monitoring-role"
  assume_role_policy   = data.aws_iam_policy_document.rds_monitoring_assume[0].json
  permissions_boundary = var.permissions_boundary_arn

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "rds_monitoring" {
  count = local.any_enhanced_monitoring ? 1 : 0

  role       = aws_iam_role.rds_monitoring[0].name
  policy_arn = "arn:${local.partition}:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

resource "aws_cloudwatch_log_group" "rds" {
  for_each = local.log_groups

  name              = "/aws/rds/instance/${each.value.identifier}/${each.value.log_type}"
  retention_in_days = each.value.retention_days
  kms_key_id        = aws_kms_key.rds[0].arn

  tags = merge(
    var.tags,
    {
      Name = "${each.value.identifier}-${each.value.log_type}"
    }
  )
}

# -----------------------------------------------------------------------------
# Parameter Groups (Enforce TLS in Transit) & RDS Instances
# -----------------------------------------------------------------------------

resource "aws_db_parameter_group" "this" {
  for_each = local.instances

  name_prefix = "${each.value.identifier}-"
  family      = each.value.parameter_group_family
  description = "Hardened parameter group for ${each.value.identifier} enforcing TLS."

  parameter {
    name         = each.value.engine == "postgres" ? "rds.force_ssl" : "require_secure_transport"
    value        = each.value.engine == "postgres" ? "1" : "ON"
    apply_method = each.value.engine == "postgres" ? "pending-reboot" : "immediate"
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = var.tags
}

resource "aws_db_instance" "this" {
  for_each = local.instances

  identifier     = each.value.identifier
  engine         = each.value.engine
  engine_version = each.value.engine_version
  instance_class = each.value.instance_class

  allocated_storage     = each.value.allocated_storage
  max_allocated_storage = each.value.max_allocated_storage
  storage_type          = each.value.storage_type
  storage_encrypted     = true
  kms_key_id            = aws_kms_key.rds[0].arn

  db_name  = each.value.effective_db
  username = each.value.username
  port     = each.value.effective_port

  # AWS Secrets Manager managed master password (no plaintext secrets in TF state)
  manage_master_user_password   = true
  master_user_secret_kms_key_id = aws_kms_key.rds[0].arn

  db_subnet_group_name   = aws_db_subnet_group.this[0].name
  vpc_security_group_ids = [aws_security_group.rds[0].id]
  parameter_group_name   = aws_db_parameter_group.this[each.key].name
  publicly_accessible    = false
  multi_az               = each.value.multi_az

  iam_database_authentication_enabled = each.value.iam_database_authentication_enabled
  auto_minor_version_upgrade          = true
  copy_tags_to_snapshot               = true
  deletion_protection                 = each.value.deletion_protection
  backup_retention_period             = each.value.backup_retention_period
  skip_final_snapshot                 = each.value.skip_final_snapshot
  final_snapshot_identifier           = each.value.skip_final_snapshot ? null : "${each.value.identifier}-final-snapshot"

  enabled_cloudwatch_logs_exports       = each.value.log_exports
  monitoring_interval                   = each.value.monitoring_interval
  monitoring_role_arn                   = each.value.monitoring_interval > 0 ? aws_iam_role.rds_monitoring[0].arn : null
  performance_insights_enabled          = each.value.performance_insights_enabled
  performance_insights_kms_key_id       = each.value.performance_insights_enabled ? aws_kms_key.rds[0].arn : null
  performance_insights_retention_period = each.value.performance_insights_enabled ? 7 : null

  tags = merge(
    var.tags,
    {
      Name = each.value.identifier
    }
  )

  depends_on = [aws_cloudwatch_log_group.rds]
}

# -----------------------------------------------------------------------------
# EKS Pod IRSA Role for RDS Access (IAM DB Auth + Secrets Manager Read)
# -----------------------------------------------------------------------------

data "aws_iam_policy_document" "pod_rds_assume" {
  count = local.create_irsa ? 1 : 0

  statement {
    sid     = "AllowEKSPodAssumeRoleWithOIDC"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_provider_host}:sub"
      values   = ["system:serviceaccount:${var.pod_service_account_namespace}:${var.pod_service_account_name}"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_provider_host}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "pod_rds_irsa" {
  count = local.create_irsa ? 1 : 0

  name                 = "${var.name_prefix}-eks-rds-pod-irsa-role"
  assume_role_policy   = data.aws_iam_policy_document.pod_rds_assume[0].json
  permissions_boundary = var.permissions_boundary_arn

  tags = var.tags
}

data "aws_iam_policy_document" "pod_rds_access" {
  count = local.create_irsa ? 1 : 0

  statement {
    sid     = "AllowRDSIAMDatabaseConnect"
    effect  = "Allow"
    actions = ["rds-db:connect"]
    resources = [
      for k, db in aws_db_instance.this :
      "arn:${local.partition}:rds-db:${local.region}:${local.account_id}:dbuser:${db.resource_id}/*"
    ]
  }

  statement {
    sid    = "AllowReadRDSSecretsManagerSecrets"
    effect = "Allow"
    actions = [
      "secretsmanager:GetSecretValue",
      "secretsmanager:DescribeSecret"
    ]
    resources = flatten([
      for k, db in aws_db_instance.this : db.master_user_secret[*].secret_arn
    ])
  }

  statement {
    sid    = "AllowDecryptRDSKMSKey"
    effect = "Allow"
    actions = [
      "kms:Decrypt",
      "kms:DescribeKey"
    ]
    resources = [aws_kms_key.rds[0].arn]
  }
}

resource "aws_iam_policy" "pod_rds_access" {
  count = local.create_irsa ? 1 : 0

  name        = "${var.name_prefix}-eks-rds-pod-access-policy"
  description = "Least-privilege IAM policy allowing EKS pods to authenticate to RDS via IAM DB auth and read RDS secrets."
  policy      = data.aws_iam_policy_document.pod_rds_access[0].json

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "pod_rds_access" {
  count = local.create_irsa ? 1 : 0

  role       = aws_iam_role.pod_rds_irsa[0].name
  policy_arn = aws_iam_policy.pod_rds_access[0].arn
}
