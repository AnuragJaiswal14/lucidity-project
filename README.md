# Hello World DevOps Platform: EKS, Docker, Helm, & Prometheus/Grafana

This repository hosts a production-hardened DevOps workflow. It provisions an AWS EKS Kubernetes cluster, deploys a containerized Flask API, and automates telemetry scrapes using Prometheus and Grafana.

## Project Structure
```text
├── .github/workflows/    # CI/CD deployment pipeline configuration
├── app/                  # Flask microservice code, requirements, and Dockerfile
├── helm/hello-world/     # Helm chart templates (Deployment, Service, ServiceMonitor)
└── terraform/            # Terraform configurations (VPC, EKS, ECR, OIDC, Monitoring)
```

---

## Prerequisites
Before starting, ensure your local workstation has:
- **AWS CLI** (configured with proper access credentials)
- **Terraform CLI** (>= 1.5.0)
- **Helm CLI** (v3+)
- **Kubectl**

---

## Step-by-Step Execution & Connection Verification

Follow these steps sequentially to verify each component and check connections between them.

### Step 1: Validate & Build Flask Application Locally
First, verify that the application codebase compiles and runs locally.
1. Navigate to the app directory:
   ```bash
   cd app
   ```
2. Build and run the docker image:
   ```bash
   docker build -t hello-world-app:local .
   ```
3. Run the container:
   ```bash
   docker run -d -p 8080:8080 --name test-app hello-world-app:local
   ```
4. Verify HTTP endpoints:
   ```bash
   curl http://localhost:8080/          # Output: Hello World
   curl http://localhost:8080/healthz   # Output: {"status":"healthy"}
   curl http://localhost:8080/metrics   # Output: Prometheus scrapes
   ```
5. Clean up local container:
   ```bash
   docker rm -f test-app
   cd ..
   ```

### Step 2: Provision Infrastructure (Terraform)
Deploy the AWS ECR registry, EKS Cluster, OIDC providers, and Prometheus Operator.
1. Navigate to the terraform directory:
   ```bash
   cd terraform
   ```
2. Initialize and plan:
   ```bash
   terraform init
   terraform plan -var-file="variable-values.tfvars"
   ```
3. Apply configurations:
   ```bash
   terraform apply -var-file="variable-values.tfvars"
   ```
4. Update local `kubeconfig` using the cluster name output:
   ```bash
   aws eks update-kubeconfig --name hello-world-cluster --region us-east-1
   ```
5. Verify nodes are healthy and joined:
   ```bash
   kubectl get nodes
   cd ..
   ```

### Step 3: Lint & Verify Helm Manifests
Test-render the Helm charts locally before installing to ensure the templates render without syntax errors.
1. Lint the chart:
   ```bash
   helm lint helm/hello-world
   ```
2. Render templates locally to inspect correctness:
   ```bash
   helm template hello-world helm/hello-world
   ```

### Step 4: Deploy the Workload to EKS via Helm
1. Retrieve the ECR registry URL from your Terraform output:
   ```bash
   # Retrieve output ecr_repository_url
   cd terraform && terraform output ecr_repository_url && cd ..
   ```
2. Log in your local docker CLI to the ECR registry:
   ```bash
   aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <YOUR_ECR_REGISTRY_URL>
   ```
3. Tag and push your local image:
   ```bash
   docker tag hello-world-app:local <YOUR_ECR_REGISTRY_URL>:latest
   docker push <YOUR_ECR_REGISTRY_URL>:latest
   ```
4. Install the Helm Chart in a new `production` namespace:
   ```bash
   helm upgrade --install hello-world ./helm/hello-world \
     --namespace production \
     --create-namespace \
     --set image.repository=<YOUR_ECR_REGISTRY_URL> \
     --set image.tag=latest
   ```
5. Track pod status until they display `Running`:
   ```bash
   kubectl get pods -n production -w
   ```
6. Port-forward the deployment service and run validation queries:
   ```bash
   kubectl port-forward -n production svc/hello-world 8080:80
   # Verify response:
   curl http://localhost:8080/
   ```

### Step 5: Verify Telemetry Scraping (Prometheus & Grafana)
Ensure that the Prometheus Operator scrapes metrics from the `hello-world` service monitor.
1. Verify the `ServiceMonitor` CR is recognized:
   ```bash
   kubectl get servicemonitors -n production
   ```
2. Access the Prometheus targets dashboard to check target scraping state:
   ```bash
   kubectl port-forward -n monitoring svc/kube-prometheus-stack-prometheus 9090:9090
   ```
   Open http://localhost:9090/targets in a web browser. Search for `hello-world` and ensure status is **UP**.
3. Access Grafana dashboards:
   ```bash
   # Retrieve default Grafana admin password
   kubectl get secret -n monitoring kube-prometheus-stack-grafana -o jsonpath="{.data.admin-password}" | base64 --decode ; echo
   
   # Forward Grafana Dashboard traffic
   kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
   ```
   Access http://localhost:3000, login as `admin`, and import/create dashboards matching the application metrics (e.g., query `flask_http_request_duration_seconds_bucket`).
