data "aws_caller_identity" "current" {}

locals {
  incident_reports_bucket = "shopops-incident-reports-${data.aws_caller_identity.current.account_id}-us-east-1"
}

data "aws_s3_bucket" "incident_reports" {
  bucket = local.incident_reports_bucket
}

resource "aws_s3_bucket_public_access_block" "incident_reports" {
  bucket                  = data.aws_s3_bucket.incident_reports.bucket
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "incident_reports" {
  bucket = data.aws_s3_bucket.incident_reports.bucket
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "incident_reports" {
  bucket = data.aws_s3_bucket.incident_reports.bucket
  versioning_configuration {
    status = "Enabled"
  }
}
