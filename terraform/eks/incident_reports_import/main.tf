terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  backend "s3" {
    bucket       = "shopops-terraform-state-877534380276"
    key          = "shopops/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
provider "aws" {}

module "incident_reports" {
  source = "../../lib/incident_reports"
}
