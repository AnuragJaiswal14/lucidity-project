aws_region       = "us-east-1"
environment      = "production"
cluster_name     = "hello-world-cluster"
cluster_version  = "1.34"

# Networking Allocations
vpc_cidr        = "10.0.0.0/16"
public_subnets  = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]
private_subnets = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]

# Compute Fleet Specifications
node_group_instance_types = ["t3.medium"]
node_group_desired_size   = 2
node_group_min_size       = 1
node_group_max_size       = 3