resource "aws_s3_bucket_public_access_block" "incident_reports" {
  bucket = "shopops-incident-reports-877534380276-us-east-1"
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "incident_reports" {
  bucket = "shopops-incident-reports-877534380276-us-east-1"
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "incident_reports" {
  bucket = "shopops-incident-reports-877534380276-us-east-1"
  versioning_configuration {
    status = "Enabled"
  }
}
