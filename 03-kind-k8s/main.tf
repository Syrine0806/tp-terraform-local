provider "kubernetes" {
  config_path    = var.kubeconfig_path # fichier généré par kind
  config_context = var.kube_context
}

locals {
  app_labels = {
    "app.kubernetes.io/name"       = "nginx"
    "app.kubernetes.io/managed-by" = "terraform"
  }
}

# Namespace dédié : isole les ressources du TP (et simplifie le nettoyage)
resource "kubernetes_namespace_v1" "lab" {
  metadata {
    name   = var.namespace
    labels = { "app.kubernetes.io/managed-by" = "terraform" }
  }
}

resource "kubernetes_deployment_v1" "web" {
  metadata {
    name      = "nginx"
    namespace = kubernetes_namespace_v1.lab.metadata[0].name
    labels    = local.app_labels
  }

  spec {
    replicas = var.replicas

    selector {
      match_labels = { "app.kubernetes.io/name" = "nginx" }
    }

    template {
      metadata {
        labels = local.app_labels
      }

      spec {
        container {
          name  = "nginx"
          image = var.nginx_image

          port {
            name           = "http"
            container_port = 80
          }

          resources {
            requests = { cpu = "50m", memory = "32Mi" }
            limits   = { cpu = "200m", memory = "128Mi" }
          }

          readiness_probe {
            http_get {
              path = "/"
              port = "http"
            }
            initial_delay_seconds = 2
            period_seconds        = 5
          }

          liveness_probe {
            http_get {
              path = "/"
              port = "http"
            }
            initial_delay_seconds = 5
            period_seconds        = 10
          }
        }
      }
    }
  }
}

# Service ClusterIP pour joindre les pods (via kubectl port-forward)
resource "kubernetes_service_v1" "web" {
  metadata {
    name      = "nginx"
    namespace = kubernetes_namespace_v1.lab.metadata[0].name
    labels    = local.app_labels
  }

  spec {
    selector = { "app.kubernetes.io/name" = "nginx" }

    port {
      name        = "http"
      port        = 80
      target_port = "http"
    }
  }
}
