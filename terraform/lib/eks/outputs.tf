output "eks_cluster_id" {
  value = module.eks_cluster.cluster_name
}

output "configure_kubectl" {
  value = "aws eks update-kubeconfig --region ${data.aws_region.current.name} --name ${module.eks_cluster.cluster_name}"
}

output "eks_node_autoscaling_group_names" {
  value = module.eks_cluster.eks_managed_node_groups_autoscaling_group_names
}

output "cluster_blocker_id" {
  value = null_resource.cluster_blocker.id
}

output "addons_blocker_id" {
  value = null_resource.addons_blocker.id
}

output "cluster_endpoint" {
  value = module.eks_cluster.cluster_endpoint
}

output "cluster_certificate_authority_data" {
  value = module.eks_cluster.cluster_certificate_authority_data
}
