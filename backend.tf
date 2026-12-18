# -----------------------------------------------------------------------------
# Remote State Backend Configuration
# -----------------------------------------------------------------------------
# Initialize per environment using partial backend configuration:
#   terraform init -backend-config=backend-configs/dev.hcl
#   terraform init -backend-config=backend-configs/prod.hcl
#
# Prerequisites:
#   - Encrypted S3 bucket with versioning and public access block enabled
#   - Native S3 lockfile (Terraform >= 1.10: use_lockfile = true) OR
#     DynamoDB table for state locking (Terraform 1.6 - 1.9: dynamodb_table)
# -----------------------------------------------------------------------------

terraform {
  backend "s3" {
    encrypt = true
    # bucket, key, region, and kms_key_id / dynamodb_table / use_lockfile
    # are supplied via -backend-config=backend-configs/<env>.hcl
  }
}
