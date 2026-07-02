output "cluster_name" {
  description = "The explicit generated operational cluster identifier string."
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "The API execution coordinate interface URL bound to the control plane."
  value       = module.eks.cluster_endpoint
}

output "cluster_security_group_id" {
  description = "Security group ID attached to the EKS control plane."
  value       = module.eks.cluster_security_group_id
}

output "vpc_id" {
  description = "The tracking VPC infrastructural root identification wrapper."
  value       = module.vpc.vpc_id
}

output "ecr_repository_url" {
  description = "The Registry URL for the hello-world Docker image ECR repository."
  value       = aws_ecr_repository.hello_world.repository_url
}

output "github_actions_role_arn" {
  description = "The IAM Role ARN that GitHub Actions needs to assume to deploy workload."
  value       = aws_iam_role.github_actions.arn
}

output "application_loadbalancer_dns" {
  description = "The public DNS hostname of the AWS Load Balancer provisioning the application."
  value       = kubernetes_service.hello_world_lb.status[0].load_balancer[0].ingress[0].hostname
}