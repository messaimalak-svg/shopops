#!/usr/bin/env bash
set -euo pipefail

AWS_REGION="${AWS_REGION:-us-east-1}"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BUDGET_FILE="${SCRIPT_DIR}/../terraform/eks/default/budget-10usd.json"
BUDGET_NAME="ShopOps-Monthly-Budget-10USD"

EXISTING_BUDGET="$(aws budgets describe-budgets \
  --account-id "${ACCOUNT_ID}" \
  --region "${AWS_REGION}" \
  --query "Budgets[?BudgetName=='${BUDGET_NAME}'].BudgetName | [0]" \
  --output text)"

if [ "${EXISTING_BUDGET}" = "${BUDGET_NAME}" ]; then
  echo "Budget ${BUDGET_NAME} already exists."
  exit 0
fi

aws budgets create-budget \
  --account-id "${ACCOUNT_ID}" \
  --region "${AWS_REGION}" \
  --budget "file://${BUDGET_FILE}"

echo "Created monthly USD 10 budget: ${BUDGET_NAME}"
