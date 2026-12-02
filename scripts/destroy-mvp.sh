#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="${ROOT_DIR}/infra/terraform/environments/mvp-demo"

echo "This will permanently destroy all MVP demo resources in ${TF_DIR}."
read -r -p "Type 'destroy' to continue: " CONFIRM
if [[ "${CONFIRM}" != "destroy" ]]; then
  echo "Aborted."
  exit 1
fi

terraform -chdir="${TF_DIR}" destroy
echo "MVP demo infrastructure destroyed cleanly."
