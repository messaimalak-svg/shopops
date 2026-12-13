
data "aws_iam_role" "lab_role" {
  name = "LabRole"
}

module "eks_cluster" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 18.31.0"

  providers = {
    kubernetes = kubernetes.cluster
  }

  cluster_name           = var.environment_name
  cluster_version        = var.cluster_version
  enable_irsa            = false
  create_iam_role        = false
  iam_role_arn           = data.aws_iam_role.lab_role.arn
  kms_key_administrators = [data.aws_iam_role.lab_role.arn]

  cluster_endpoint_public_access = true

  vpc_id = var.vpc_id

  subnet_ids               = var.subnet_ids
  control_plane_subnet_ids = var.subnet_ids

  cluster_addons = {
    coredns = {
      most_recent = true
    }

    kube-proxy = {
      most_recent = true
    }

    vpc-cni = {
      most_recent = true
    }

    aws-ebs-csi-driver = {
      most_recent = true
    }
  }

  eks_managed_node_groups = {
    shopops_workers = {
      name            = "shopops-workers"
      create_iam_role = false
      iam_role_arn    = data.aws_iam_role.lab_role.arn
      instance_types  = ["t3.medium"]

      min_size     = 1
      max_size     = 3
      desired_size = 2

      subnet_ids = var.subnet_ids

      # Make the feature gate available to nodeadm-config before cloud-init runs.
      user_data_template_path = "${path.module}/nodeadm_user_data.tpl"

      force_update_version = true
    }
  }

  node_security_group_additional_rules = {
    ingress_self_all = {
      description = "Node to node communication"
      protocol    = "-1"
      from_port   = 0
      to_port     = 0
      type        = "ingress"
      self        = true
    }

    egress_all = {
      description      = "Node outbound traffic"
      protocol         = "-1"
      from_port        = 0
      to_port          = 0
      type             = "egress"
      cidr_blocks      = ["0.0.0.0/0"]
      ipv6_cidr_blocks = ["::/0"]
    }

    ingress_cluster_to_node_all_traffic = {
      description                   = "Cluster API to worker nodes"
      protocol                      = "-1"
      from_port                     = 0
      to_port                       = 0
      type                          = "ingress"
      source_cluster_security_group = true
    }
  }

  tags = var.tags
}

resource "null_resource" "cluster_blocker" {
  depends_on = [module.eks_cluster]
}

resource "null_resource" "addons_blocker" {
  depends_on = [module.eks_cluster]
}

