data "aws_iam_role" "lab_role" {
  name = "LabRole"
}

module "monitoring" {
  source = "../../lib/monitoring"

  lambda_role_arn = data.aws_iam_role.lab_role.arn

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

resource "helm_release" "metrics_server" {
  name       = "metrics-server"
  repository = "https://kubernetes-sigs.github.io/metrics-server/"
  chart      = "metrics-server"
  version    = "3.14.0"
  namespace  = "kube-system"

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

      additionalPrometheusRulesMap = {
        "shopops-crashloopbackoff" = {
          groups = [
            {
              name = "shopops.workload-health"
              rules = [
                {
                  alert = "ShopOpsCrashLoopBackOff"
                  expr  = "kube_pod_container_status_waiting_reason{reason=\"CrashLoopBackOff\"} == 1"
                  "for" = "5m"
                  labels = {
                    severity = "warning"
                  }
                  annotations = {
                    summary     = "Container is repeatedly restarting"
                    description = "Container {{ $labels.container }} in pod {{ $labels.namespace }}/{{ $labels.pod }} has been in CrashLoopBackOff for at least 5 minutes."
                  }
                }
              ]
            }
          ]
        }
      }

      grafana = {
        persistence = {
          enabled          = true
          storageClassName = kubernetes_storage_class_v1.gp3.metadata[0].name
          accessModes      = ["ReadWriteOnce"]
          size             = "5Gi"
        }

        sidecar = {
          dashboards = {
            enabled         = true
            label           = "grafana_dashboard"
            labelValue      = "1"
            searchNamespace = "ALL"
          }
        }
      }
    })
  ]

  depends_on = [
    kubernetes_storage_class_v1.gp3
  ]
}

resource "kubernetes_config_map_v1" "shopops_grafana_dashboard" {
  metadata {
    name      = "shopops-overview-dashboard"
    namespace = kubernetes_namespace_v1.monitoring.metadata[0].name
    labels = {
      grafana_dashboard = "1"
    }
  }

  data = {
    "shopops-overview.json" = file("${path.module}/values/shopops-overview.json")
  }

  depends_on = [
    helm_release.kube_prometheus_stack
  ]
}
