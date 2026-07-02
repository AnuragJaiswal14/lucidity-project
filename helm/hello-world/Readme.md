# Hello World Helm Chart

This Helm chart handles the Kubernetes manifest lifecycle (Deployment, Service, Ingress, ServiceAccount, HPA, and ServiceMonitor) for deploying the Flask microservice.

## Chart Components
- **Deployment**: Configures container securityContext constraints, limits CPU/Memory resources, runs as non-root user `10001`, and mounts a writeable ephemeral `/tmp` volume to satisfy the container's read-only root filesystem.
- **Service & Ingress**: Exposes ports and sets up AWS Application Load Balancer (ALB) controller mapping annotations.
- **ServiceMonitor**: Configures scraping metrics on `/metrics` for Prometheus metrics collection.
- **HorizontalPodAutoscaler (HPA)**: Auto-scales replicas between 2 and 5 instances based on target CPU utilization threshold (80%).

## Local Verification Commands

To verify the chart rendering locally without connection to a cluster, execute these commands from the root directory:

### 1. Lint the Helm Chart
Ensure chart structure, Chart.yaml definitions, and variable formatting are correct:
```bash
helm lint helm/hello-world
```

### 2. Render and Inspect Templates
Test-render the YAML manifests using default values to verify they validate successfully:
```bash
helm template hello-world helm/hello-world
```

### 3. Render with Target Overrides
Verify that value injection works correctly:
```bash
helm template hello-world helm/hello-world \
  --set image.repository=123456789012.dkr.ecr.us-east-1.amazonaws.com/hello-world-app \
  --set image.tag=abcdef123
```

---

## Deployment & Verification (Active Cluster)

Ensure your terminal context is authenticated to EKS first (`aws eks update-kubeconfig ...`).

### 1. Deploy the Application
Install or upgrade the application deployment in a custom namespace (`production`):
```bash
helm upgrade --install hello-world ./helm/hello-world \
  --namespace production \
  --create-namespace \
  -f ./helm/hello-world/values.yaml \
  --set image.repository=123456789012.dkr.ecr.us-east-1.amazonaws.com/hello-world-app \
  --set image.tag=latest
```

### 2. Monitor Pod Deployment
Ensure all replicas become healthy and ready:
```bash
kubectl get pods -n production -l "app.kubernetes.io/name=hello-world" -w
```

### 3. Verify Local Connectivity (Port Forwarding)
Port-forward the ClusterIP service traffic locally to test endpoint responses:
```bash
kubectl port-forward -n production svc/hello-world 8080:80
```
Then query the endpoints from another shell session:
```bash
curl http://localhost:8080/
curl http://localhost:8080/healthz
curl http://localhost:8080/metrics
```

### 4. Verify External Egress via Managed NLB
Since Terraform provisions an external Network Load Balancer (NLB) for the application, you can test public access by calling its DNS hostname directly:
```bash
# Get hostname (from the terraform outputs directory)
cd terraform && terraform output application_loadbalancer_dns && cd ..

# Query the public hostname (replaces curl port-forwarding)
curl http://<application_loadbalancer_dns>
```
