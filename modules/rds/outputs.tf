output "rds_security_group_id" {
  description = "Security group ID attached to the RDS instances."
  value       = local.has_rds_instances ? aws_security_group.rds[0].id : null
}

output "rds_subnet_group_name" {
  description = "Name of the RDS private DB subnet group."
  value       = local.has_rds_instances ? aws_db_subnet_group.this[0].name : null
}

output "rds_kms_key_arn" {
  description = "ARN of the KMS CMK used to encrypt RDS storage, secrets, Performance Insights, and logs."
  value       = local.has_rds_instances ? aws_kms_key.rds[0].arn : null
}

output "rds_endpoints" {
  description = "Map of RDS instance keys to their connection endpoint (host:port)."
  value       = { for k, db in aws_db_instance.this : k => db.endpoint }
}

output "rds_addresses" {
  description = "Map of RDS instance keys to their private DNS hostname."
  value       = { for k, db in aws_db_instance.this : k => db.address }
}

output "rds_ports" {
  description = "Map of RDS instance keys to their listening port."
  value       = { for k, db in aws_db_instance.this : k => db.port }
}

output "rds_master_user_secret_arns" {
  description = "Map of RDS instance keys to the AWS Secrets Manager ARN holding their managed master credentials."
  value       = { for k, db in aws_db_instance.this : k => one(db.master_user_secret[*].secret_arn) }
}

output "pod_rds_irsa_role_arn" {
  description = "ARN of the IRSA IAM role for EKS pods to access RDS via IAM DB auth and Secrets Manager."
  value       = local.create_irsa ? aws_iam_role.pod_rds_irsa[0].arn : null
}
