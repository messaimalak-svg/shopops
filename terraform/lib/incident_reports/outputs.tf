output "bucket_name" {
  description = "S3 bucket for ShopOps incident reports"
  value       = data.aws_s3_bucket.incident_reports.bucket
}

output "bucket_arn" {
  description = "S3 bucket ARN"
  value       = data.aws_s3_bucket.incident_reports.arn
}
