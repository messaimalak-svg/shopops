
output "catalog_db_endpoint" {
  description = "Writer endpoint for the catalog database"
  value       = var.enable_managed_services ? module.catalog_rds[0].cluster_endpoint : null
}

output "catalog_db_database_name" {
  description = "Database name for the catalog database"
  value       = var.enable_managed_services ? module.catalog_rds[0].cluster_database_name : null
}

output "catalog_db_master_password" {
  description = "Master password for the catalog database"
  value       = var.enable_managed_services ? module.catalog_rds[0].cluster_master_password : null
  sensitive   = true
}

output "catalog_db_master_username" {
  description = "Master username for the catalog database"
  value       = var.enable_managed_services ? module.catalog_rds[0].cluster_master_username : null
  sensitive   = true
}

output "catalog_db_port" {
  description = "Port for the catalog database"
  value       = var.enable_managed_services ? module.catalog_rds[0].cluster_port : null
}

output "catalog_db_reader_endpoint" {
  description = "A read-only endpoint for the catalog database"
  value       = var.enable_managed_services ? module.catalog_rds[0].cluster_reader_endpoint : null
}

output "catalog_db_arn" {
  description = "ARN for the catalog database"
  value       = var.enable_managed_services ? module.catalog_rds[0].cluster_arn : null
}

output "orders_db_endpoint" {
  description = "Writer endpoint for the orders database"
  value       = var.enable_managed_services ? module.orders_rds[0].cluster_endpoint : null
}

output "orders_db_database_name" {
  description = "Database name for the orders database"
  value       = var.enable_managed_services ? module.orders_rds[0].cluster_database_name : null
}

output "orders_db_master_password" {
  description = "Master password for the orders database"
  value       = var.enable_managed_services ? module.orders_rds[0].cluster_master_password : null
  sensitive   = true
}

output "orders_db_master_username" {
  description = "Master username for the orders database"
  value       = var.enable_managed_services ? module.orders_rds[0].cluster_master_username : null
  sensitive   = true
}

output "orders_db_port" {
  description = "Port for the orders database"
  value       = var.enable_managed_services ? module.orders_rds[0].cluster_port : null
}

output "orders_db_reader_endpoint" {
  description = "Read-only endpoint for the orders database"
  value       = var.enable_managed_services ? module.orders_rds[0].cluster_reader_endpoint : null
}

output "orders_db_arn" {
  description = "ARN for the orders database"
  value       = var.enable_managed_services ? module.orders_rds[0].cluster_arn : null
}

output "carts_dynamodb_table_arn" {
  description = "ARN of the carts DynamoDB table"
  value       = module.dynamodb_carts.dynamodb_table_arn
}

output "carts_dynamodb_table_name" {
  description = "Name of the carts DynamoDB table"
  value       = module.dynamodb_carts.dynamodb_table_id
}

output "carts_dynamodb_policy_arn" {
  description = "ARN of IAM policy to access carts DynamoDB table"
  value       = aws_iam_policy.carts_dynamo.arn
}

output "mq_broker_id" {
  value       = null
  description = "AmazonMQ broker ID (disabled for EKS)"
}

output "mq_broker_arn" {
  value       = null
  description = "AmazonMQ broker ARN (disabled for EKS)"
}

output "mq_broker_endpoint" {
  value       = null
  description = "AmazonMQ broker endpoint (disabled for EKS)"
}

output "mq_password" {
  value       = null
  sensitive   = true
  description = "AmazonMQ Admin password (disabled for EKS)"
}

output "mq_user" {
  value       = null
  description = "AmazonMQ Admin user (disabled for EKS)"
}

output "checkout_elasticache_arn" {
  value       = null
  description = "Checkout Redis ElastiCache ARN (disabled for EKS)"
}

output "checkout_elasticache_primary_endpoint" {
  value       = null
  description = "Checkout Redis hostname (disabled for EKS)"
}

output "checkout_elasticache_reader_endpoint" {
  value       = null
  description = "Checkout Redis reader hostname (disabled for EKS)"
}

output "checkout_elasticache_port" {
  value       = null
  description = "Checkout Redis port (disabled for EKS)"
}

output "catalog_opensearch_endpoint" {
  description = "Catalog OpenSearch endpoint (disabled for EKS)"
  value       = null
}

output "catalog_opensearch_master_username" {
  description = "Catalog OpenSearch username (disabled for EKS)"
  value       = null
  sensitive   = true
}

output "catalog_opensearch_master_password" {
  description = "Catalog OpenSearch password (disabled for EKS)"
  value       = null
  sensitive   = true
}

output "incidents_dynamodb_table_name" {
  description = "Name of the ShopOps incidents DynamoDB table"
  value       = aws_dynamodb_table.incidents.name
}
