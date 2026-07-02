# Architecture Flow & Platform Design

This document details the architectural layout, traffic routing flows, CI/CD pipeline states, and telemetry ingestion loops defined across this DevOps workspace.

---

## 1. High-Level System Architecture

The following diagram illustrates the relationship between the AWS network topology, the Amazon EKS control plane, and the Kubernetes resource layers (workloads and monitoring):

```mermaid
graph TD
    subgraph AWS Cloud Account
        subgraph VPC Network [VPC: 10.0.0.0/16]
            subgraph Public Subnets [Public Subnets x3]
                NAT[NAT Gateway]
                NLB[AWS Network Load Balancer]
            end
            
            subgraph Private Subnets [Private Subnets x3]
                subgraph EKS Cluster [EKS Cluster: hello-world-cluster]
                    subgraph Namespace: Production [Namespace: production]
                        AppPods[Flask App Pods x2]
                        AppSvc[ClusterIP Service: hello-world]
                    end
                    
                    subgraph Namespace: Monitoring [Namespace: monitoring]
                        Prometheus[Prometheus Server]
                        Grafana[Grafana Dashboard]
                        SMonitor[ServiceMonitor CRD]
                    end
                end
            end
        end
        
        ECR[Amazon ECR: hello-world-app]
        OIDC[IAM OIDC Identity Provider]
        ActionRole[IAM Role: github-actions-eks-role]
    end

    %% External Connections
    User([External User]) -->|HTTP Port 80| NLB
    NLB -->|Target Group Port 8080| AppPods
    
    %% Scrape Loop
    Prometheus -->|Polls metrics via ServiceMonitor| AppSvc
    AppSvc -->|Route scrape requests| AppPods
    Grafana -->|Queries Data Source| Prometheus
    
    %% CI/CD Authentication
    GitHub[GitHub Actions Runner] -->|Assume Role via OIDC| ActionRole
    ActionRole -->|Pushes Image| ECR
    ActionRole -->|Authenticates Kubeconfig| EKS Cluster
    
    %% Private Egress routing
    EKS Cluster -->|Pulls Images| ECR
    PrivateSubnets -.->|Outbound Egress| NAT
```

---

## 2. CI/CD Deployment Flow (GitHub Actions)

When a commit is merged or pushed to the `master` branch, the pipeline executes the following sequence:

```mermaid
sequenceDiagram
    autonumber
    participant GH as GitHub Actions Runner
    participant OIDC as AWS OIDC Provider
    participant STS as AWS Security Token Service (STS)
    participant ECR as AWS ECR Registry
    participant EKS as AWS EKS Cluster
    
    GH->>OIDC: Request JWT token validation
    OIDC-->>GH: Return signed Web Identity Token
    GH->>STS: AssumeRoleWithWebIdentity (signed token + Role ARN)
    STS-->>GH: Return temporary AWS security credentials
    GH->>ECR: Login & Push built Flask Docker Image (latest/git-sha)
    GH->>EKS: Update local kubeconfig & execute Helm upgrade
    EKS-->>GH: Apply Deployment, Service, ServiceMonitor, and ServiceAccount
```

---

## 3. Request Traffic Routing Flow

External traffic originating from public internet users is routed to the application pods through the following path:

```mermaid
flowchart LR
    A[External User] -->|HTTP Port 80| B(AWS Network Load Balancer)
    B -->|Instance Target Group: NodePort| C(EKS Node Group Instance)
    C -->|Kube-Proxy Routing| D(Kubernetes Service: hello-world-external-lb)
    D -->|Target Port 8080| E(Flask Container: app.py)
```

1. **Egress Gateway Entry**: Users send requests to the public DNS address of the AWS Network Load Balancer (NLB).
2. **Cluster Transport**: The NLB forwards the packets to EKS worker node targets using dynamic target group routing.
3. **Internal Routing**: Inside EKS, `kube-proxy` processes target selection rules, routing the traffic to the corresponding Flask application pod endpoints in the `production` namespace.
4. **App Service**: Gunicorn listens on port `8080` inside the Flask container to process and return the HTTP response ("Hello World").

---

## 4. Telemetry Scrape & Visualization Flow

Metrics are gathered and exposed to administrators through a declarative pull model:

```mermaid
flowchart TD
    App[Flask Pod: /metrics] -->|Prometheus-Flask-Exporter| Svc[hello-world ClusterIP Service]
    Svc -->|Target endpoints mapping| SM[ServiceMonitor CR]
    SM -->|Matched by selector| Prom[Prometheus Operator Scrape Engine]
    Prom -->|TSDB Storage| Grafana[Grafana UI Dashboards]
```

1. **Instrumentation**: The Flask microservice runs `prometheus_flask_exporter` to generate hit-count rates and request latency histograms, exposing them on the private HTTP endpoint `/metrics`.
2. **Declaration**: The Helm chart deploys a `ServiceMonitor` resource containing selectors matching the ClusterIP Service label.
3. **Scrape Loop**: Prometheus Operator monitors cluster events. Detecting this `ServiceMonitor`, it automatically adds the service target to its active scrape loops and fetches metrics every 15 seconds.
4. **Visualization**: System operators access Grafana, which queries Prometheus TSDB data, and visualize request trends in real-time.
