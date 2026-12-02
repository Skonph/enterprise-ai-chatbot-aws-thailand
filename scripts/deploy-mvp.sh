#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="${ROOT_DIR}/infra/terraform/environments/mvp-demo"
REGION="${AWS_REGION:-ap-southeast-7}"

echo "Reading Terraform outputs..."
SOURCE_BUCKET="$(terraform -chdir="${TF_DIR}" output -raw build_source_bucket)"
CB_PROJECT="$(terraform -chdir="${TF_DIR}" output -raw codebuild_project_name)"
CLUSTER_NAME="$(terraform -chdir="${TF_DIR}" output -raw ecs_cluster_name)"
DEMO_URL="$(terraform -chdir="${TF_DIR}" output -raw demo_url)"

TMP_ZIP="$(mktemp -t enterprise-ai-src).zip"
trap 'rm -f "${TMP_ZIP}"' EXIT

echo "Packaging app/, sample-docs/, and buildspec.yml..."
(cd "${ROOT_DIR}" && zip -rq "${TMP_ZIP}" app sample-docs buildspec.yml)

echo "Uploading source bundle to s3://${SOURCE_BUCKET}/source.zip..."
aws s3 cp "${TMP_ZIP}" "s3://${SOURCE_BUCKET}/source.zip" --region "${REGION}"

echo "Starting AWS CodeBuild project ${CB_PROJECT} in ${REGION}..."
BUILD_ID="$(aws codebuild start-build --project-name "${CB_PROJECT}" --region "${REGION}" --query "build.id" --output text)"
echo "Build ID: ${BUILD_ID}"

while true; do
  STATUS="$(aws codebuild batch-get-builds --ids "${BUILD_ID}" --region "${REGION}" --query "builds[0].buildStatus" --output text)"
  echo "  CodeBuild status: ${STATUS}"
  if [[ "${STATUS}" == "SUCCEEDED" ]]; then
    break
  elif [[ "${STATUS}" == "FAILED" || "${STATUS}" == "FAULT" || "${STATUS}" == "STOPPED" || "${STATUS}" == "TIMED_OUT" ]]; then
    echo "ERROR: CodeBuild finished with status ${STATUS}. Check CloudWatch logs for ${CB_PROJECT}."
    exit 1
  fi
  sleep 15
done

echo "Forcing ECS Fargate rollout for all 3 services in ${CLUSTER_NAME}..."
for svc in ai-gateway chatbot-ui rag-ingestor; do
  aws ecs update-service --cluster "${CLUSTER_NAME}" --service "${svc}" --force-new-deployment --region "${REGION}" >/dev/null
  echo "  Triggered rollout: ${svc}"
done

echo ""
echo "Deployment triggered! Wait ~90 seconds for ECS health checks and OpenSearch seeding, then open:"
echo "  ${DEMO_URL}"
