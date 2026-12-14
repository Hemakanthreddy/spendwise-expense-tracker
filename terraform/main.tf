
# =========================
# Monitoring Namespace
# =========================

resource "kubernetes_namespace_v1" "monitoring" {
  metadata {
    name = "monitoring"
  }
}

# =========================
# Kubernetes Services
# =========================

resource "kubernetes_service_v1" "spendwise" {
  metadata {
    name      = "spendwise"
    namespace = "default"
  }

  spec {
    selector = {
      app = "spendwise"
    }

    port {
      port        = 8000
      target_port = 8000
    }

    type = "ClusterIP"
  }

  wait_for_load_balancer = false
}

resource "kubernetes_service_v1" "grafana" {
  metadata {
    name      = "grafana"
    namespace = "monitoring"
  }

  spec {
    selector = {
      app = "grafana"
    }

    port {
      port        = 3000
      target_port = 3000
    }

    type = "ClusterIP"
  }

  wait_for_load_balancer = false
}

resource "kubernetes_service_v1" "prometheus" {
  metadata {
    name      = "prometheus"
    namespace = "monitoring"
  }

  spec {
    selector = {
      app = "prometheus"
    }

    port {
      port        = 9090
      target_port = 9090
    }

    type = "ClusterIP"
  }

  wait_for_load_balancer = false
}

# =========================
# SpendWise Deployment
# =========================

resource "kubernetes_deployment_v1" "spendwise" {
  metadata {
    name      = "spendwise"
    namespace = "default"
  }

  wait_for_rollout = false

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "spendwise"
      }
    }

    template {
      metadata {
        labels = {
          app = "spendwise"
        }
      }

      spec {
        automount_service_account_token = false
        enable_service_links            = false

        container {
          name              = "spendwise"
          image             = "hemakanthreddy/spendwise:33"
          image_pull_policy = "IfNotPresent"

          port {
            container_port = 8000
          }

          env {
            name  = "SPENDWISE_DB_PATH"
            value = "/data/expenses.db"
          }

          volume_mount {
            name       = "database"
            mount_path = "/data"
          }
        }

        volume {
          name = "database"

          persistent_volume_claim {
            claim_name = "spendwise-data"
          }
        }
      }
    }
  }
}

# =========================
# Grafana Deployment
# =========================

resource "kubernetes_deployment_v1" "grafana" {
  metadata {
    name      = "grafana"
    namespace = "monitoring"
  }

  wait_for_rollout = false

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "grafana"
      }
    }

    template {
      metadata {
        labels = {
          app = "grafana"
        }
      }

      spec {
        automount_service_account_token = false
        enable_service_links            = false

        container {
          name              = "grafana"
          image             = "grafana/grafana:latest"
          image_pull_policy = "Always"

          port {
            container_port = 3000
          }

          volume_mount {
            name       = "grafana-storage"
            mount_path = "/var/lib/grafana"
          }
        }

        volume {
          name = "grafana-storage"

          persistent_volume_claim {
            claim_name = "grafana-data"
          }
        }
      }
    }
  }
}

# =========================
# Prometheus Deployment
# =========================

resource "kubernetes_deployment_v1" "prometheus" {
  metadata {
    name      = "prometheus"
    namespace = "monitoring"
  }

  wait_for_rollout = false

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "prometheus"
      }
    }

    template {
      metadata {
        labels = {
          app = "prometheus"
        }
      }

      spec {
        automount_service_account_token = false
        enable_service_links            = false

        container {
          name              = "prometheus"
          image             = "prom/prometheus:latest"
          image_pull_policy = "Always"

          args = [
            "--config.file=/etc/prometheus/prometheus.yml",
            "--storage.tsdb.path=/prometheus"
          ]

          port {
            container_port = 9090
          }

          volume_mount {
            name       = "config"
            mount_path = "/etc/prometheus"
          }

          volume_mount {
            name       = "data"
            mount_path = "/prometheus"
          }
        }

        volume {
          name = "config"

          config_map {
            name = "prometheus-config"
          }
        }

        volume {
          name = "data"

          persistent_volume_claim {
            claim_name = "prometheus-data"
          }
        }
      }
    }
  }
}

# =========================
# Persistent Volume Claims
# =========================

resource "kubernetes_persistent_volume_claim_v1" "spendwise_data" {
  metadata {
    name      = "spendwise-data"
    namespace = "default"
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = "standard"
    volume_mode        = "Filesystem"
    volume_name        = "pvc-e07e2f1d-331b-417a-a38e-78f0b0e1ae64"

    resources {
      requests = {
        storage = "1Gi"
      }
    }
  }
}

resource "kubernetes_persistent_volume_claim_v1" "grafana_data" {
  metadata {
    name      = "grafana-data"
    namespace = "monitoring"
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = "standard"
    volume_mode        = "Filesystem"
    volume_name        = "pvc-f72c56e2-a3cc-4fa1-b5a7-2e687f693343"

    resources {
      requests = {
        storage = "1Gi"
      }
    }
  }
}

resource "kubernetes_persistent_volume_claim_v1" "prometheus_data" {
  metadata {
    name      = "prometheus-data"
    namespace = "monitoring"
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = "standard"
    volume_mode        = "Filesystem"
    volume_name        = "pvc-f7db42e7-e839-4ced-bc81-dd70cea657d9"

    resources {
      requests = {
        storage = "2Gi"
      }
    }
  }
}

# =========================
# Prometheus ConfigMap
# =========================

locals {
  prometheus_config = yamldecode(
    file("${path.module}/../monitoring/prometheus-configmap.yaml")
  )
}

resource "kubernetes_config_map_v1" "prometheus_config" {
  metadata {
    name      = "prometheus-config"
    namespace = "monitoring"
  }

  data = {
    "alerts.yml"     = local.prometheus_config.data["alerts.yml"]
    "prometheus.yml" = local.prometheus_config.data["prometheus.yml"]
  }
}
