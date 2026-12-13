
resource "kubernetes_namespace_v1" "retail" {
  depends_on = [
    data.kubernetes_nodes.vpc_ready_nodes
  ]

  metadata {
    name   = "retail"
    labels = var.istio_enabled ? local.istio_labels : {}
  }
}

resource "kubernetes_config_map_v1_data" "aws_auth_node_identity" {
  force = true

  metadata {
    name      = "aws-auth"
    namespace = "kube-system"
  }

  data = {
    # SessionName is the EC2 instance ID and matches nodeadm's node name.
    mapRoles = yamlencode([
      {
        rolearn  = data.aws_iam_role.lab_role.arn
        username = "system:node:{{SessionName}}"
        groups   = ["system:bootstrappers", "system:nodes"]
      }
    ])
  }
}

resource "kubernetes_role_v1" "jenkins_ui_deployer" {
  metadata {
    name      = "jenkins-ui-deployer"
    namespace = kubernetes_namespace_v1.retail.metadata[0].name
  }

  rule {
    api_groups     = ["apps"]
    resources      = ["deployments"]
    resource_names = ["ui"]
    verbs          = ["get", "patch", "watch"]
  }
}

resource "kubernetes_role_binding_v1" "jenkins_ui_deployer" {
  metadata {
    name      = "jenkins-ui-deployer"
    namespace = kubernetes_namespace_v1.retail.metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = kubernetes_role_v1.jenkins_ui_deployer.metadata[0].name
  }

  subject {
    kind      = "User"
    name      = "system:node:${module.jenkins.jenkins_instance_id}"
    api_group = "rbac.authorization.k8s.io"
  }
}

resource "random_password" "catalog_db" {
  length  = 24
  special = false
}

locals {
  istio_labels = {
    istio-injection = "enabled"
  }

  kubeconfig = yamlencode({
    apiVersion      = "v1"
    kind            = "Config"
    current-context = "terraform"
    clusters = [{
      name = module.retail_app_eks.eks_cluster_id
      cluster = {
        certificate-authority-data = module.retail_app_eks.cluster_certificate_authority_data
        server                     = module.retail_app_eks.cluster_endpoint
      }
    }]
    contexts = [{
      name = "terraform"
      context = {
        cluster = module.retail_app_eks.eks_cluster_id
        user    = "terraform"
      }
    }]
    users = [{
      name = "terraform"
      user = {
        token = data.aws_eks_cluster_auth.this.token
      }
    }]
  })
}

module "container_images" {
  source = "../../lib/images"

  container_image_overrides = var.container_image_overrides
}

resource "null_resource" "cluster_blocker" {
  triggers = {
    blocker = module.retail_app_eks.cluster_blocker_id
  }
}

resource "null_resource" "addons_blocker" {
  triggers = {
    blocker = module.retail_app_eks.addons_blocker_id
  }
}

resource "time_sleep" "workloads" {
  create_duration  = "30s"
  destroy_duration = "60s"

  depends_on = [
    null_resource.addons_blocker
  ]
}

data "kubernetes_nodes" "vpc_ready_nodes" {
  depends_on = [time_sleep.workloads]

  metadata {
    labels = {
      "vpc.amazonaws.com/has-trunk-attached" = "true"
    }
  }
}

resource "helm_release" "catalog" {
  name      = "catalog"
  chart     = "../../../src/catalog/chart"
  namespace = kubernetes_namespace_v1.retail.metadata[0].name

  values = [
    templatefile("${path.module}/values/catalog.yaml", {
      image_repository              = module.container_images.result.catalog.repository
      image_tag                     = module.container_images.result.catalog.tag
      opentelemetry_enabled         = var.opentelemetry_enabled
      opentelemetry_instrumentation = ""
      database_password             = random_password.catalog_db.result
    })
  ]
}

resource "helm_release" "carts" {
  name      = "carts"
  chart     = "../../../src/cart/chart"
  namespace = kubernetes_namespace_v1.retail.metadata[0].name

  values = [
    templatefile("${path.module}/values/carts.yaml", {
      image_repository              = module.container_images.result.cart.repository
      image_tag                     = module.container_images.result.cart.tag
      opentelemetry_enabled         = var.opentelemetry_enabled
      opentelemetry_instrumentation = ""
      table_name                    = module.dependencies.carts_dynamodb_table_name
    })
  ]
}

resource "helm_release" "checkout" {
  name      = "checkout"
  chart     = "../../../src/checkout/chart"
  namespace = kubernetes_namespace_v1.retail.metadata[0].name

  values = [
    templatefile("${path.module}/values/checkout.yaml", {
      image_repository              = module.container_images.result.checkout.repository
      image_tag                     = module.container_images.result.checkout.tag
      opentelemetry_enabled         = var.opentelemetry_enabled
      opentelemetry_instrumentation = ""
      redis_address                 = "checkout-redis.checkout.svc.cluster.local"
      redis_port                    = 6379
    })
  ]
}

resource "helm_release" "orders" {
  name      = "orders"
  chart     = "../../../src/orders/chart"
  namespace = kubernetes_namespace_v1.retail.metadata[0].name

  values = [
    templatefile("${path.module}/values/orders.yaml", {
      image_repository              = module.container_images.result.orders.repository
      image_tag                     = module.container_images.result.orders.tag
      opentelemetry_enabled         = var.opentelemetry_enabled
      opentelemetry_instrumentation = ""
    })
  ]
}

resource "helm_release" "ui" {
  depends_on = [
    helm_release.catalog,
    helm_release.carts,
    helm_release.checkout,
    helm_release.orders
  ]

  name      = "ui"
  chart     = "../../../src/ui/chart"
  namespace = kubernetes_namespace_v1.retail.metadata[0].name

  values = [
    templatefile("${path.module}/values/ui.yaml", {
      image_repository              = module.container_images.result.ui.repository
      image_tag                     = module.container_images.result.ui.tag
      opentelemetry_enabled         = var.opentelemetry_enabled
      opentelemetry_instrumentation = ""
      istio_enabled                 = var.istio_enabled
      search_enabled                = false
    })
  ]
}

resource "time_sleep" "restart_pods" {
  triggers = {
    opentelemetry_enabled = var.opentelemetry_enabled
  }

  create_duration = "30s"

  depends_on = [
    helm_release.ui
  ]
}

resource "null_resource" "restart_pods" {
  depends_on = [time_sleep.restart_pods]

  triggers = {
    opentelemetry_enabled = var.opentelemetry_enabled
  }

  provisioner "local-exec" {
    interpreter = ["powershell.exe", "-NoProfile", "-NonInteractive", "-Command"]

    environment = {
      KUBECONFIG = local.kubeconfig
    }

    command = <<-EOT
      $kubeconfigPath = Join-Path $env:TEMP "shopops-kubeconfig.yaml"

      try {
        $env:KUBECONFIG | Out-File -FilePath $kubeconfigPath -Encoding ascii

        kubectl delete pod -A -l app.kubernetes.io/owner=retail-store-sample --kubeconfig $kubeconfigPath

        if ($LASTEXITCODE -ne 0) {
          throw "kubectl delete pod failed with exit code $LASTEXITCODE"
        }
      }
      finally {
        Remove-Item -Path $kubeconfigPath -Force -ErrorAction SilentlyContinue
      }
    EOT
  }
}
