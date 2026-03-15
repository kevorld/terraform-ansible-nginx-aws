#!/usr/bin/env bash
# deploy.sh — One-command deploy: Terraform + Ansible
set -euo pipefail

# ── Colour helpers ───────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; CYAN='\033[0;36m'; NC='\033[0m'
info()    { echo -e "${CYAN}[INFO]${NC}  $*"; }
success() { echo -e "${GREEN}[OK]${NC}    $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }

# ── Required env vars ────────────────────────────────────────────────────────
: "${AWS_ACCESS_KEY_ID:?Set AWS_ACCESS_KEY_ID}"
: "${AWS_SECRET_ACCESS_KEY:?Set AWS_SECRET_ACCESS_KEY}"
: "${KEY_NAME:?Set KEY_NAME (EC2 key pair name without .pem)}"

export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-ap-southeast-2}"
ALLOWED_CIDR="${ALLOWED_CIDR:-0.0.0.0/0}"
AMI_ID="${AMI_ID:-}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="${SCRIPT_DIR}/terraform"
ANSIBLE_DIR="${SCRIPT_DIR}/ansible"

info "Region: ${AWS_DEFAULT_REGION}"
info "Key:    ${KEY_NAME}"
info "CIDR:   ${ALLOWED_CIDR}"

# ── Terraform ────────────────────────────────────────────────────────────────
info "Initialising Terraform..."
cd "${TF_DIR}"
terraform init -upgrade -input=false

info "Planning..."
terraform plan \
  -var "key_name=${KEY_NAME}" \
  -var "allowed_cidr=${ALLOWED_CIDR}" \
  -var "ami_id=${AMI_ID}" \
  -var "region=${AWS_DEFAULT_REGION}" \
  -out=tfplan

info "Applying..."
terraform apply -auto-approve tfplan

PUBLIC_IP="$(terraform output -raw public_ip)"
INSTANCE_ID="$(terraform output -raw instance_id)"
success "EC2 instance ${INSTANCE_ID} — EIP ${PUBLIC_IP}"

# ── Inventory ────────────────────────────────────────────────────────────────
info "Writing Ansible inventory..."
mkdir -p "${ANSIBLE_DIR}/inventory"
cat > "${ANSIBLE_DIR}/inventory/hosts.ini" <<EOF
[web]
${PUBLIC_IP} ansible_user=ec2-user ansible_ssh_private_key_file=~/.ssh/${KEY_NAME}.pem

[web:vars]
ansible_python_interpreter=/usr/bin/python3
EOF
success "Inventory written to ansible/inventory/hosts.ini"

# ── SSH readiness ────────────────────────────────────────────────────────────
info "Waiting for SSH on ${PUBLIC_IP}..."
SSH_OPTS="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -o BatchMode=yes"
TIMEOUT=300
ELAPSED=0
while ! ssh ${SSH_OPTS} -i "${HOME}/.ssh/${KEY_NAME}.pem" "ec2-user@${PUBLIC_IP}" exit 2>/dev/null; do
  if [ "${ELAPSED}" -ge "${TIMEOUT}" ]; then
    error "SSH not available after ${TIMEOUT}s — check security group and key pair"
  fi
  echo -n "."
  sleep 10
  ELAPSED=$((ELAPSED + 10))
done
echo ""
success "SSH ready"

# ── Ansible ──────────────────────────────────────────────────────────────────
info "Running Ansible playbook..."
cd "${ANSIBLE_DIR}"
ansible-playbook playbook.yml \
  --extra-vars "ssl_cn=${PUBLIC_IP}" \
  --private-key "${HOME}/.ssh/${KEY_NAME}.pem"

# ── Done ─────────────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}════════════════════════════════════════════════════════${NC}"
success "Deployment complete!"
echo -e "  SCADA Dashboard: ${CYAN}https://${PUBLIC_IP}${NC}"
echo -e "  SSH:             ${CYAN}ssh -i ~/.ssh/${KEY_NAME}.pem ec2-user@${PUBLIC_IP}${NC}"
echo -e "  Verify HTTPS:    ${CYAN}curl -k -I https://${PUBLIC_IP}${NC}"
echo -e "${GREEN}════════════════════════════════════════════════════════${NC}"
