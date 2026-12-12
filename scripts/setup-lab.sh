#!/usr/bin/env bash
set -euo pipefail

AWS_REGION="${AWS_REGION:-us-east-1}"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
STATE_BUCKET="shopops-terraform-state-${ACCOUNT_ID}"

aws iam get-role --role-name LabRole --query 'Role.Arn' --output text

if ! aws s3api head-bucket --bucket "${STATE_BUCKET}" --region "${AWS_REGION}" >/dev/null 2>&1; then
  if [ "${AWS_REGION}" = "us-east-1" ]; then
    aws s3api create-bucket --bucket "${STATE_BUCKET}" --region "${AWS_REGION}"
  else
    aws s3api create-bucket \
      --bucket "${STATE_BUCKET}" \
      --region "${AWS_REGION}" \
      --create-bucket-configuration LocationConstraint="${AWS_REGION}"
  fi
fi

aws s3api put-bucket-versioning \
  --bucket "${STATE_BUCKET}" \
  --versioning-configuration Status=Enabled

aws s3api put-public-access-block \
  --bucket "${STATE_BUCKET}" \
  --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

echo "STATE_BUCKET=${STATE_BUCKET}"
echo "terraform init -reconfigure \\"
echo "  -backend-config=\\\"bucket=${STATE_BUCKET}\\\" \\"
echo "  -backend-config=\\\"key=shopops/terraform.tfstate\\\" \\"
echo "  -backend-config=\\\"region=${AWS_REGION}\\\" \\"
echo "  -backend-config=\\\"encrypt=true\\\" \\"
echo "  -backend-config=\\\"use_lockfile=true\\\""
