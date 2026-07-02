# Terraform Infrastructure Provisioning

This directory manages the IaC (Infrastructure as Code) defining the VPC, AWS EKS Cluster, ECR registry, and monitoring integrations.

## Architecture Highlights
- **VPC Module**: Creates a multi-AZ subnetwork spanning 3 public and 3 private subnets, routing through a single NAT Gateway for private egress.
- **EKS Module**: provisions a managed Kubernetes control plane running v1.34 with a general-purpose worker node pool (t3.medium instances). It integrates EKS access entries for administrative delegation.
- **ECR Repository**: Configures a dedicated Docker registry (`hello-world-app`) with automated vulnerability image scanning enabled.
- **Helm Provider Integrations**: Bootstraps the platform namespace and deploys the Prometheus-Operator Prometheus/Grafana stack (`kube-prometheus-stack`).
- **OpenID Connect Role**: Configures OIDC Federation, providing token-based authentication access bounds for GitHub Actions CI/CD.
- **Application Load Balancer (NLB)**: Provisions a Kubernetes-managed AWS Network Load Balancer (NLB) mapped directly to EKS nodes for secure external traffic egress.

## Provisioning Guide

### 1. Prerequisites
Ensure you have the following installed locally:
- [Terraform CLI](https://developer.hashicorp.com/terraform/downloads) (>= 1.5.0)
- [AWS CLI](https://aws.amazon.com/cli/) (Installed and authenticated)
- [Kubectl](https://kubernetes.io/docs/tasks/tools/) (Matching the cluster version)

### 2. AWS Authentication
Configure your active session terminal using:
```bash
aws configure
```

### 3. Initialize Workspaces & Modules
Fetch modules and initialize providers:
```bash
terraform init
```

### 4. Code Validation & Planning
Perform dry-run verification to analyze the plan execution:
```bash
terraform validate
terraform plan -var-file="variable-values.tfvars"
```

### 5. Applying Changes
Execute the planned topology on AWS:
```bash
terraform apply -var-file="variable-values.tfvars"
```

---

## Infrastructure Access Verification

### 1. Fetch EKS Credentials (Kubeconfig)
Update your local kubeconfig to target the new EKS cluster API endpoint:
```bash
aws eks update-kubeconfig --name hello-world-cluster --region us-east-1
```

### 2. Verify Nodes
Validate that node group workers have successfully joined the EKS control plane:
```bash
kubectl get nodes -o wide
```

### 3. Verify Monitoring Deployments
Check that the monitoring namespaces and Prometheus Operator pods are running:
```bash
kubectl get ns
kubectl get pods -n monitoring
```

### 4. Access Grafana Dashboard
Get the default Grafana administrative credentials (user is `admin`):
```bash
kubectl get secret --namespace monitoring kube-prometheus-stack-grafana -o jsonpath="{.data.admin-password}" | base64 --decode ; echo
```
Forward traffic to Grafana UI:
```bash
kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
```
Open http://localhost:3000 in your browser to inspect dashboards.

### 5. Access Prometheus
Forward traffic to Prometheus UI:
```bash
kubectl port-forward -n monitoring svc/kube-prometheus-stack-prometheus 9090:9090
```
Open http://localhost:9090 in your browser.

### 6. Verify Application Access via External NLB
Once EKS has successfully routed resources, you can query the Terraform-managed external load balancer endpoint:
```bash
# Retrieve the public DNS host name of the Load Balancer
terraform output application_loadbalancer_dns

# Query the endpoint directly via HTTP
curl http://<application_loadbalancer_dns_output>
```