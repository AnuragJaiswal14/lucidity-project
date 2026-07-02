# --- Production Namespace ---
resource "kubernetes_namespace" "production" {
  metadata {
    name = "production"
  }
}

# --- Application Load Balancer Service ---
# Managed directly by Terraform to provision an AWS Network Load Balancer (NLB)
resource "kubernetes_service" "hello_world_lb" {
  metadata {
    name      = "hello-world-external-lb"
    namespace = kubernetes_namespace.production.metadata[0].name
    annotations = {
      # Configures AWS Integration to provision an external NLB
      "service.beta.kubernetes.io/aws-load-balancer-type"            = "external"
      "service.beta.kubernetes.io/aws-load-balancer-nlb-target-type" = "instance"
      "service.beta.kubernetes.io/aws-load-balancer-scheme"         = "internet-facing"
    }
  }

  spec {
    selector = {
      "app.kubernetes.io/name"     = "hello-world"
      "app.kubernetes.io/instance" = "hello-world"
    }

    port {
      name        = "http"
      port        = 80
      target_port = 8080
      protocol    = "TCP"
    }

    type = "LoadBalancer"
  }
}
