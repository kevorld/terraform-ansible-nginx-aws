#!/usr/bin/env bash
# cleanup.sh — Destroy all AWS resources created by deploy.sh
set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="${SCRIPT_DIR}/terraform"

echo -e "${YELLOW}"
echo "  ╔══════════════════════════════════════════╗"
echo "  ║   WARNING: This will DESTROY all AWS     ║"
echo "  ║   resources created by deploy.sh!        ║"
echo "  ╚══════════════════════════════════════════╝"
echo -e "${NC}"
echo -n "Type 'yes' to confirm destruction: "
read -r CONFIRM

if [ "${CONFIRM}" != "yes" ]; then
  echo "Aborted."
  exit 0
fi

: "${AWS_ACCESS_KEY_ID:?Set AWS_ACCESS_KEY_ID}"
: "${AWS_SECRET_ACCESS_KEY:?Set AWS_SECRET_ACCESS_KEY}"
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-ap-southeast-2}"
KEY_NAME="${KEY_NAME:-placeholder}"

cd "${TF_DIR}"
echo -e "${RED}Destroying infrastructure...${NC}"
terraform destroy -auto-approve -var "key_name=${KEY_NAME}"

echo -e "${GREEN}All resources destroyed.${NC}"
