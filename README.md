# Hello World DevOps Platform: EKS, Docker, Helm, & Prometheus/Grafana

This repository hosts a production-hardened DevOps workspace designed to provision a secure, monitored containerized workflow on AWS. It uses Infrastructure as Code (Terraform) to bootstrap a VPC, ECR Registry, EKS cluster, OpenID Connect authentication provider, and Prometheus/Grafana stack, before deploying a Python Flask API via Helm.

---

## Project Directory Map
- [.github/workflows/](file:///c:/Users/Anurag/Desktop/PROJECTS/lucidity-project/.github/workflows): GitHub Actions pipeline and [OIDC Setup Guide](file:///c:/Users/Anurag/Desktop/PROJECTS/lucidity-project/.github/workflows/Readme.md)
- [app/](file:///c:/Users/Anurag/Desktop/PROJECTS/lucidity-project/app): Flask microservice codebase, requirements, and secure non-root Dockerfile
- [helm/hello-world/](file:///c:/Users/Anurag/Desktop/PROJECTS/lucidity-project/helm/hello-world): Helm chart templates (Deployment, Service, ServiceMonitor, ServiceAccount)
- [terraform/](file:///c:/Users/Anurag/Desktop/PROJECTS/lucidity-project/terraform): Terraform configurations (VPC, EKS, ECR, OIDC Role, Monitoring Stack)

---

## 🛠️ Step-by-Step Provisioning & Connection Setup Flow

Follow this sequence of steps to configure, deploy, connect, and observe the entire platform.

### Step 1: Pre-flight Verification & Local Code Validation
Validate that the Flask application and container packaging work locally prior to EKS deployment.

1. **Verify Local Python Execution**:
   Navigate into the app folder and set up a virtual environment:
   ```bash
   cd app
   python3 -m venv venv
   source venv/bin/activate  # Windows: .\venv\Scripts\activate
   pip install -r requirements.txt
   python app.py
   ```
   Open another terminal and check local endpoints:
   ```bash
   curl http://localhost:8080/          # Output: Hello World
   curl http://localhost:8080/healthz   # Output: {"status":"healthy"}
   curl http://localhost:8080/metrics   # Output: Exporter metrics
   ```
   Press `Ctrl+C` to terminate the process.

2. **Verify Local Docker Container Execution**:
   Test the non-root container packaging and path permissions:
   ```bash
   docker build -t hello-world-app:local .
   docker run -d -p 8080:8080 --name test-container hello-world-app:local
   ```
   Verify endpoints return 200 responses:
   ```bash
   curl http://localhost:8080/healthz
   ```
   Clean up the container:
   ```bash
   docker rm -f test-container
   cd ..
   ```

---

### Step 2: Infrastructure Provisioning (Terraform)
Provision EKS and ECR on AWS, along with OIDC mappings and Prometheus/Grafana.

1. **Authenticate to AWS**:
   Ensure your AWS CLI credentials are set:
   ```bash
   aws configure
   ```

2. **Initialize Workspace & Modules**:
   ```bash
   cd terraform
   terraform init
   ```

3. **Validate & Plan Topology**:
   Verify syntax correctness and review changes:
   ```bash
   terraform validate
   terraform plan -var-file="variable-values.tfvars"
   ```

4. **Deploy Infrastructure**:
   Execute the plan (takes ~15–20 minutes):
   ```bash
   terraform apply -var-file="variable-values.tfvars"
   ```

5. **Authenticate Kubectl**:
   Update your local `kubeconfig` using the cluster name output:
   ```bash
   aws eks update-kubeconfig --name hello-world-cluster --region us-east-1
   ```

6. **Verify Cluster Workers & Monitoring Deployment**:
   Check that EKS worker nodes and Prometheus Operator are active:
   ```bash
   kubectl get nodes -o wide
   kubectl get ns
   kubectl get pods -n monitoring
   ```
   *Leave the terminal open in the `terraform` directory for the next steps.*

---

### Step 3: Connect CI/CD & Deploy via GitHub Actions

1. **Retrieve the ECR Registry & OIDC Role ARN**:
   Run the outputs command in the `terraform` directory:
   ```bash
   terraform output ecr_repository_url
   terraform output github_actions_role_arn
   ```
   *Save these values.*

2. **Update GitHub Workflow Credentials**:
   Open [.github/workflows/deploy.yaml](file:///c:/Users/Anurag/Desktop/PROJECTS/lucidity-project/.github/workflows/deploy.yaml) and replace the dummy ARN on line 21 with the `github_actions_role_arn` output.

3. **Initialize ECR Docker Login**:
   Authenticate your local docker daemon to ECR:
   ```bash
   aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <YOUR_ECR_REPOSITORY_URL>
   ```

4. **Push Docker Image to AWS ECR**:
   Tag and push your local app image to AWS:
   ```bash
   docker tag hello-world-app:local <YOUR_ECR_REPOSITORY_URL>:latest
   docker push <YOUR_ECR_REPOSITORY_URL>:latest
   ```

5. **Deploy the Workload using Helm**:
   Bootstrap the workload deployment into EKS:
   ```bash
   cd ..
   helm upgrade --install hello-world ./helm/hello-world \
     --namespace production \
     --create-namespace \
     --set image.repository=<YOUR_ECR_REPOSITORY_URL> \
     --set image.tag=latest
   ```

6. **Verify Workload Health & Access via External NLB**:
   Wait until all pods show as `Running`:
   ```bash
   kubectl get pods -n production -w
   ```
   You can verify access using port-forwarding:
   ```bash
   kubectl port-forward -n production svc/hello-world 8080:80
   # Then curl in another shell:
   curl http://localhost:8080/
   ```
   
   **Alternatively (and recommended)**, test using the public Network Load Balancer (NLB) managed directly by Terraform:
   ```bash
   # In the terraform directory, fetch the DNS name:
   cd terraform && terraform output application_loadbalancer_dns && cd ..
   
   # Query the endpoint directly:
   curl http://<YOUR_APPLICATION_LOADBALANCER_DNS>
   ```

---

### Step 4: Observability Verification (Prometheus & Grafana)
Verify that the monitoring stack successfully scrapes and visualizes the application telemetry metrics.

1. **Verify Service Scraper Target Status**:
   Expose the Prometheus dashboard:
   ```bash
   kubectl port-forward -n monitoring svc/kube-prometheus-stack-prometheus 9090:9090
   ```
   Open http://localhost:9090/targets in a web browser. Locate the `hello-world` target and confirm status is **UP**.

2. **Retrieve Grafana Credentials**:
   Retrieve the decapsulated administrative password:
   ```bash
   kubectl get secret --namespace monitoring kube-prometheus-stack-grafana -o jsonpath="{.data.admin-password}" | base64 --decode ; echo
   ```

3. **Expose Grafana UI**:
   ```bash
   kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
   ```
   Access http://localhost:3000 in your browser, log in as user `admin`, and monitor incoming request volume using custom dashboards mapping metrics like `flask_http_request_duration_seconds`.

