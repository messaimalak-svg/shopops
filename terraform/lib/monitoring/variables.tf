
variable "lambda_role_arn" {
  description = "Existing LabRole ARN used by Lambda"
  type        = string
}

variable "incidents_table_name" {
  description = "DynamoDB table storing ShopOps incidents"
  type        = string
}

variable "reports_bucket_name" {
  description = "S3 bucket storing incident JSON reports"
  type        = string
}
variable "eks_node_autoscaling_group_names" {
  description = "Auto Scaling Group names for ShopOps EKS worker nodes"
  type        = list(string)
}