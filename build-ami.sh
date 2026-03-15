#!/usr/bin/env bash
# build-ami.sh — Build a pre-baked nginx + SCADA AMI with Packer
set -euo pipefail

CYAN='\033[0;36m'; GREEN='\033[0;32m'; NC='\033[0m'
info()    { echo -e "${CYAN}[INFO]${NC}  $*"; }
success() { echo -e "${GREEN}[OK]${NC}    $*"; }

: "${AWS_ACCESS_KEY_ID:?Set AWS_ACCESS_KEY_ID}"
: "${AWS_SECRET_ACCESS_KEY:?Set AWS_SECRET_ACCESS_KEY}"
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-ap-southeast-2}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKER_DIR="${SCRIPT_DIR}/packer"

info "Initialising Packer plugins..."
cd "${PACKER_DIR}"
packer init .

info "Validating Packer template..."
packer validate .

info "Building AMI (this takes ~10 minutes)..."
packer build .

# Extract AMI ID from manifest
if command -v jq &>/dev/null && [ -f packer-manifest.json ]; then
  AMI_ID=$(jq -r '.builds[-1].artifact_id' packer-manifest.json | cut -d: -f2)
  echo ""
  success "AMI built successfully!"
  echo -e "  AMI ID: ${CYAN}${AMI_ID}${NC}"
  echo ""
  echo "To deploy using this AMI, run:"
  echo -e "  ${CYAN}AMI_ID=${AMI_ID} ./deploy.sh${NC}"
else
  success "Build complete. Check packer-manifest.json for the AMI ID."
fi
