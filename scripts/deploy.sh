#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# deploy.sh — One-click deploy for Hermes Agent on AWS
# Usage: ./scripts/deploy.sh [--auto-approve]
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$SCRIPT_DIR/../terraform"
AUTO_APPROVE="${1:-}"

# ── Colour helpers ─────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info()    { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }

# ── Pre-flight checks ──────────────────────────────────────────────────────────
command -v terraform >/dev/null 2>&1 || error "Terraform not found. Install from https://developer.hashicorp.com/terraform/downloads"
command -v aws       >/dev/null 2>&1 || error "AWS CLI not found. Install from https://aws.amazon.com/cli/"

info "Checking AWS credentials..."
aws sts get-caller-identity --output table || error "AWS credentials not configured. Run: aws configure"

# ── tfvars check ──────────────────────────────────────────────────────────────
if [[ ! -f "$TF_DIR/terraform.tfvars" ]]; then
  warn "terraform.tfvars not found."
  warn "Copying from terraform.tfvars.example — please edit it with your IP before deploying."
  cp "$TF_DIR/terraform.tfvars.example" "$TF_DIR/terraform.tfvars"
  echo ""
  warn "Open terraform/terraform.tfvars and set your_ip_cidr, then re-run this script."
  exit 1
fi

if grep -q "YOUR_PUBLIC_IP" "$TF_DIR/terraform.tfvars"; then
  error "Please replace 'YOUR_PUBLIC_IP' in terraform/terraform.tfvars with your actual public IP."
fi

# ── Terraform ─────────────────────────────────────────────────────────────────
cd "$TF_DIR"

info "Initialising Terraform..."
terraform init -upgrade

info "Validating configuration..."
terraform validate

info "Planning deployment..."
terraform plan -out=tfplan

if [[ "$AUTO_APPROVE" == "--auto-approve" ]]; then
  info "Applying (auto-approved)..."
  terraform apply tfplan
else
  echo ""
  echo -e "${YELLOW}Review the plan above. Type 'yes' to proceed or Ctrl-C to cancel.${NC}"
  terraform apply tfplan
fi

rm -f tfplan

echo ""
info "──────────────────────────────────────────────"
info "Deployment complete! Key outputs:"
echo ""
terraform output
info "──────────────────────────────────────────────"
info "Connect via Session Manager:"
terraform output -raw session_manager_url
echo ""
