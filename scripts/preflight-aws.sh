#!/usr/bin/env bash
set -euo pipefail

REGION="${AWS_REGION:-ap-southeast-7}"

echo "1. Checking AWS caller identity..."
aws sts get-caller-identity --output table

echo "2. Checking opt-in status for region ${REGION}..."
OPT_STATUS=$(aws account get-region-opt-status --region-name "${REGION}" --query "RegionOptStatus" --output text 2>/dev/null || echo "UNKNOWN")
echo "   Region ${REGION} status: ${OPT_STATUS}"
if [[ "${OPT_STATUS}" == "DISABLED" || "${OPT_STATUS}" == "DISABLING" ]]; then
  echo "ERROR: Region ${REGION} is not enabled. Enable it in AWS Console -> Account -> AWS Regions, or run:"
  echo "  aws account enable-region --region-name ${REGION}"
  exit 1
fi

echo "3. Ensuring required AWS Service-Linked Roles exist..."
for svc in es.amazonaws.com ecs.amazonaws.com; do
  if aws iam create-service-linked-role --aws-service-name "${svc}" >/dev/null 2>&1; then
    echo "   Created service-linked role for ${svc}"
  else
    echo "   Service-linked role for ${svc} already exists (OK)"
  fi
done

echo "4. Checking Bedrock foundation model availability in ${REGION}..."
aws bedrock list-foundation-models --region "${REGION}" --query "modelSummaries[?contains(modelId, 'nova')].modelId" --output table || true

echo "Preflight checks complete."
