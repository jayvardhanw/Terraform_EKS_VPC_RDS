# AWS EKS & VPC Modular Terraform Platform

Production-ready, modular Terraform codebase for provisioning an **Amazon EKS cluster** inside a hardened **Multi-AZ VPC** with **least-privilege IAM roles, OIDC/IRSA, KMS encryption, and EKS Access Entries**.

## Architecture

```mermaid
flowchart TB
  subgraph AWS["AWS Account / Region"]
    subgraph VPC["VPC (Multi-AZ)"]
      IGW["Internet Gateway"]
      subgraph Pub["Public Subnets (AZ 1..N)"]
        NAT["NAT Gateways (Single or Per-AZ)"]
      end
      subgraph Priv["Private Subnets (AZ 1..N)"]
        EKS["EKS Control Plane ENIs (Private API)"]
        NG["EKS Managed Node Groups (IMDSv2 + KMS EBS)"]
        RDS["RDS Instances (Private Subnets + TLS + KMS)"]
        EP["VPC Endpoints (S3 Gateway + ECR/STS/Logs/EC2/Secrets)"]
      end
    end
    KMS["KMS CMK (Secrets, EBS, RDS, CW Logs)"]
    CW["CloudWatch Logs (VPC Flow Logs, EKS & RDS Logs)"]
    IAM["IAM (Cluster Role, Node Role, Admin/ReadOnly, OIDC IRSA)"]
  end

  IGW --> Pub
  Pub --> NAT
  Priv --> NAT
  Priv --> EP
  EKS --> NG
  NG -->|SG Ingress Port 5432/3306| RDS
  EKS --> KMS
  RDS --> KMS
  EKS --> CW
  RDS --> CW
  IAM --> EKS
  IAM --> NG
  IAM -->|Pod IRSA| RDS
```

## Directory Structure

```text
.
├── backend.tf                  # Remote S3 state backend template (partial config)
├── backend-configs/
│   ├── dev.hcl                 # Dev remote state backend config
│   └── prod.hcl                # Prod remote state backend config
├── environments/
│   ├── dev.tfvars              # Dev environment configuration (cost-optimized)
│   └── prod.tfvars             # Prod environment configuration (3-AZ HA + VPC endpoints)
├── main.tf                     # Root orchestration wiring VPC, IAM, and EKS modules
├── variables.tf                # Root input variables
├── outputs.tf                  # Root outputs
├── providers.tf                # AWS provider with default_tags
├── versions.tf                 # Terraform & provider version constraints
├── Makefile                    # Standard devops commands (fmt, init, validate, lint, plan)
├── .tflint.hcl                 # TFLint ruleset configuration
├── .pre-commit-config.yaml     # Pre-commit hooks (fmt, validate, tflint, checkov, docs)
└── modules/
    ├── vpc/                    # Multi-AZ VPC, subnets, NAT, Flow Logs, VPC Endpoints
    ├── iam/                    # Cluster, Node, and MFA-enforced Admin/ReadOnly IAM roles
    ├── eks/                    # EKS cluster, KMS, CW logs, SGs, Node Groups, IRSA, Add-ons
    └── rds/                    # Private-subnet RDS instances, KMS, Secrets Manager, Pod IRSA
```

## DevOps & Security Best Practices Implemented

### Networking (`modules/vpc`)
- Multi-AZ public and private subnets (`map_public_ip_on_launch = false` on all subnets).
- Automatic EKS discovery tags (`kubernetes.io/role/elb`, `kubernetes.io/role/internal-elb`, `kubernetes.io/cluster/<name>`).
- Configurable NAT strategy: single NAT Gateway for `dev`, dedicated NAT Gateway per AZ for `prod`.
- Default Security Group locked down (empty ingress/egress per CIS AWS Benchmark).
- VPC Flow Logs (`ALL` traffic) shipped to a KMS-encrypted CloudWatch Log Group via a least-privilege IAM role.
- S3 Gateway VPC Endpoint enabled by default (keeps ECR image layer traffic off NAT Gateways) plus configurable Interface VPC Endpoints (`ecr.api`, `ecr.dkr`, `sts`, `logs`, `ec2`).

### Identity & Access Management (`modules/iam` + `modules/eks/irsa.tf`)
- **EKS Cluster Role**: Scoped to `AmazonEKSClusterPolicy` and `AmazonEKSVPCResourceController`.
- **EKS Node Role**: Uses `AmazonEKSWorkerNodePolicy`, `AmazonEC2ContainerRegistryReadOnly`, and `AmazonSSMManagedInstanceCore` (SSM Session Manager instead of SSH/bastions). `AmazonEKS_CNI_Policy` is intentionally excluded from the node instance profile when using IRSA.
- **EKS Access Entries**: Uses modern `API` authentication mode (`aws_eks_access_entry` + `aws_eks_access_policy_association`) rather than the legacy `aws-auth` ConfigMap.
- **MFA-Protected Access Roles**: Dedicated `eks-admin-role` and `eks-readonly-role` with optional `aws:MultiFactorAuthPresent` enforcement and permissions boundary support.
- **OIDC & IRSA**: Least-privilege IAM Roles for Service Accounts (constraining both `:sub` and `:aud = sts.amazonaws.com`) for:
  - `vpc-cni` (`kube-system:aws-node`)
  - `aws-ebs-csi-driver` (`kube-system:ebs-csi-controller-sa`, including KMS permissions)
  - `aws-load-balancer-controller` (`kube-system:aws-load-balancer-controller`)
  - `cluster-autoscaler` (`kube-system:cluster-autoscaler`, scoped to cluster tags)

### EKS Cluster & Compute (`modules/eks`)
- Customer-managed KMS key with automatic key rotation encrypting Kubernetes `secrets`, EBS volumes, and CloudWatch Logs.
- Pre-created CloudWatch Log Group with configurable retention and all 5 control-plane log types enabled (`api`, `audit`, `authenticator`, `controllerManager`, `scheduler`).
- Private Kubernetes API endpoint enabled by default (`endpoint_public_access = false`); public access requires explicit CIDR allowlisting.
- Hardened Launch Templates enforcing **IMDSv2** (`http_tokens = "required"`), detailed CloudWatch EC2 monitoring, and KMS-encrypted `gp3` EBS root volumes.
- Managed Add-ons (`vpc-cni`, `kube-proxy`, `eks-pod-identity-agent`, `coredns`, `aws-ebs-csi-driver`) ordered cleanly around node group readiness.

### Relational Databases (`modules/rds`)
- **Private Placement**: Deployed in `aws_db_subnet_group` backed by the VPC's private subnets with `publicly_accessible = false`.
- **EKS Pod Access (Network + Identity)**:
  - Dedicated RDS security group (`rds-sg`) permitting database port ingress **only** from `module.eks.node_security_group_id` and `module.eks.cluster_security_group_id` (plus optional VPN CIDRs).
  - Optional IRSA role (`pod_rds_irsa_role_arn`) granting EKS pods `rds-db:connect` (IAM DB auth) and scoped Secrets Manager + KMS decrypt access.
- **Data Protection & Operations**:
  - KMS CMK encryption for storage, AWS Secrets Manager-managed master credentials (`manage_master_user_password = true`, zero plaintext passwords in Terraform state), Performance Insights, and CloudWatch log exports.
  - Enforced TLS in transit via custom `aws_db_parameter_group` (`rds.force_ssl = 1` / `require_secure_transport = ON`).
  - Enhanced Monitoring (`monitoring_interval = 60`), automated backups, Multi-AZ & deletion protection enabled in `prod.tfvars`.

## Usage

### Prerequisites
- Terraform `>= 1.6.0`
- AWS CLI configured with permissions to provision VPC, IAM, KMS, CloudWatch, and EKS resources
- An existing S3 bucket (versioned & encrypted) for Terraform remote state (update `backend-configs/<env>.hcl`)

### Deploy

```bash
# 1. Initialize backend for target environment (dev or prod)
terraform init -backend-config=backend-configs/dev.hcl

# 2. Format and validate
terraform fmt -check -recursive
terraform validate

# 3. Plan & Apply
terraform plan -var-file=environments/dev.tfvars -out=dev.tfplan
terraform apply dev.tfplan
```

Or via `Makefile`:

```bash
make init ENV=dev
make validate
make plan ENV=dev
make apply ENV=dev
```

### Connect with `kubectl`

Because `endpoint_public_access` defaults to `false`, connect from inside the VPC (via VPN, Direct Connect, or an SSM-enabled jump host), or temporarily set `endpoint_public_access = true` with `public_access_cidrs = ["<YOUR_IP>/32"]` in your `.tfvars`:

```bash
aws eks update-kubeconfig --region us-east-1 --name platform-dev-eks
kubectl get nodes
```
