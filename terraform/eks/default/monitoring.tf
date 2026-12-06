module "monitoring" {
  source = "../../lib/monitoring"

  lambda_role_arn = "arn:aws:iam::877534380276:role/LabRole"

  incidents_table_name = module.dependencies.incidents_dynamodb_table_name
  reports_bucket_name  = module.incident_reports.bucket_name

  eks_node_autoscaling_group_names = module.retail_app_eks.eks_node_autoscaling_group_names
}
resource "kubernetes_namespace_v1" "monitoring" {
  metadata {
    name = "monitoring"
  }

  depends_on = [
    module.retail_app_eks
  ]
}

resource "helm_release" "kube_prometheus_stack" {
  name       = "kube-prometheus-stack"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  version    = "94.4.0"
  namespace  = kubernetes_namespace_v1.monitoring.metadata[0].name

  values = [
    yamlencode({
      prometheus = {
        prometheusSpec = {
          storageSpec = {
            volumeClaimTemplate = {
              spec = {
                storageClassName = kubernetes_storage_class_v1.gp3.metadata[0].name
                accessModes      = ["ReadWriteOnce"]
                resources = {
                  requests = {
                    storage = "10Gi"
                  }
                }
              }
            }
          }
        }
      }

      grafana = {
        persistence = {
          enabled          = true
          storageClassName = kubernetes_storage_class_v1.gp3.metadata[0].name
          accessModes      = ["ReadWriteOnce"]
          size             = "5Gi"
        }
      }
    })
  ]

  depends_on = [
    kubernetes_storage_class_v1.gp3
  ]
}