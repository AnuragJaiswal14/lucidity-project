variable "aws_region" {
  type        = string
  description = "The target AWS Region for infrastructure deployment."
}

variable "environment" {
  type        = string
  description = "Deployment environment designation name tag (e.g., dev, stage, prod)."
}

variable "vpc_cidr" {
  type        = string
  description = "The foundational CIDR block assigned to the primary VPC framework."
}

variable "public_subnets" {
  type        = list(string)
  description = "A list of CIDR allocation strings specifying Public Subnet bounds."
}

variable "private_subnets" {
  type        = list(string)
  description = "A list of CIDR allocation strings specifying Private Subnet bounds."
}

variable "cluster_name" {
  type        = string
  description = "The explicit name identity for the EKS control plane cluster."
}

variable "cluster_version" {
  type        = string
  description = "The structural Kubernetes minor engine version release target."
}

variable "node_group_instance_types" {
  type        = list(string)
  description = "EC2 computing instance types bound to execution worker node definitions."
}

variable "node_group_desired_size" {
  type        = number
  description = "Initial footprint instance size provisioning target for worker fleets."
}

variable "node_group_min_size" {
  type        = number
  description = "Lower bounding auto-scaling threshold parameter tracking floor counts."
}

variable "node_group_max_size" {
  type        = number
  description = "Upper bounding auto-scaling limit ceiling constraint metric values."
}