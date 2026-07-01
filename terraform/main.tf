data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  tags = {
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

# --- Network Management Topology Module ---
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name                 = "${var.cluster_name}-vpc"
  cidr                 = var.vpc_cidr
  azs                  = slice(data.aws_availability_zones.available.names, 0, 3)
  private_subnets      = var.private_subnets
  public_subnets       = var.public_subnets
  
  enable_nat_gateway   = true
  single_nat_gateway   = true # Cost optimization for non-prod environments
  enable_dns_hostnames = true

  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }

  tags = local.tags
}

# --- EKS Compute Cluster Domain Module ---
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.0"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  cluster_endpoint_public_access = true
  vpc_id                         = module.vpc.vpc_id
  subnet_ids                     = module.vpc.private_subnets

  # Enables IAM Roles for Service Accounts (IRSA) functionality
  enable_irsa = true

  # Allow creator of the cluster to have admin access automatically
  enable_cluster_creator_admin_permissions = true

  # Grant EKS access to GitHub Actions pipeline IAM role
  access_entries = {
    github_actions = {
      kubernetes_groups = []
      principal_arn     = aws_iam_role.github_actions.arn

      policy_associations = {
        admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }

  eks_managed_node_groups = {
    general = {
      desired_size = var.node_group_desired_size
      min_size     = var.node_group_min_size
      max_size     = var.node_group_max_size

      instance_types = var.node_group_instance_types
      capacity_type  = "ON_DEMAND"

      tags = local.tags
    }
  }

  tags = local.tags
}