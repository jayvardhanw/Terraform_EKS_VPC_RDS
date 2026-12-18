# Example remote backend configuration for PROD
# Copy or update with your provisioned state bucket & lock configuration
bucket       = "my-org-terraform-state-prod"
key          = "eks-platform/prod/terraform.tfstate"
region       = "us-east-1"
encrypt      = true
use_lockfile = true # Terraform >= 1.10; for 1.6-1.9 use: dynamodb_table = "terraform-state-locks-prod"
