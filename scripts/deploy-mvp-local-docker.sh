#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="${ROOT_DIR}/infra/terraform/environments/mvp-demo"
REGION="${AWS_REGION:-ap-southeast-7}"

if ! command -v docker >/dev/null 2>&1 || ! docker info >/dev/null 2>&1; then
  echo "Docker daemon is not running."
  echo "On macOS, install and start Colima + Docker CLI in your terminal:"
  echo "  brew install docker colima && colima start"
  exit 1
fi

echo "Reading AWS account & Terraform outputs..."
AWS_ACCOUNT_ID="$(aws sts get-caller-identity --query "Account" --output text)"
CLUSTER_NAME="$(terraform -chdir="${TF_DIR}" output -raw ecs_cluster_name)"
DEMO_URL="$(terraform -chdir="${TF_DIR}" output -raw demo_url)"
PROJECT_NAME="${CLUSTER_NAME%-cluster}"
ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"

echo "Logging in to Amazon ECR (${ECR_REGISTRY})..."
aws ecr get-login-password --region "${REGION}" | docker login --username AWS --password-stdin "${ECR_REGISTRY}"

echo "Building and pushing linux/amd64 images for ECS Fargate..."
docker build --platform linux/amd64 -t "${ECR_REGISTRY}/${PROJECT_NAME}/ai-gateway:latest" "${ROOT_DIR}/app/ai-gateway"
docker push "${ECR_REGISTRY}/${PROJECT_NAME}/ai-gateway:latest"

docker build --platform linux/amd64 -t "${ECR_REGISTRY}/${PROJECT_NAME}/chatbot-ui:latest" "${ROOT_DIR}/app/chatbot-ui"
docker push "${ECR_REGISTRY}/${PROJECT_NAME}/chatbot-ui:latest"

docker build --platform linux/amd64 -f "${ROOT_DIR}/app/rag-ingestor/Dockerfile" -t "${ECR_REGISTRY}/${PROJECT_NAME}/rag-ingestor:latest" "${ROOT_DIR}"
docker push "${ECR_REGISTRY}/${PROJECT_NAME}/rag-ingestor:latest"

echo "Forcing ECS Fargate rollout for all 3 services in ${CLUSTER_NAME}..."
for svc in ai-gateway chatbot-ui rag-ingestor; do
  aws ecs update-service --cluster "${CLUSTER_NAME}" --service "${svc}" --force-new-deployment --region "${REGION}" >/dev/null
  echo "  Triggered rollout: ${svc}"
done

echo ""
echo "Deployment triggered! Wait ~90 seconds for ECS health checks and OpenSearch seeding, then open:"
echo "  ${DEMO_URL}"
