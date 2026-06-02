#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# deploy.sh — One-click deploy for Hermes Agent on AWS
# Platforms: Linux, macOS, WSL2
# Usage:     ./scripts/deploy.sh [--auto-approve]
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$SCRIPT_DIR/../terraform"
AUTO_APPROVE="${1:-}"

# ── Colour helpers ─────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }
step()  { echo -e "${CYAN}[STEP]${NC}  $*"; }

# ── Pre-flight checks ──────────────────────────────────────────────────────────
command -v terraform >/dev/null 2>&1 || error "Terraform not found. Install: https://developer.hashicorp.com/terraform/downloads"
command -v aws       >/dev/null 2>&1 || error "AWS CLI not found. Install: https://aws.amazon.com/cli/"
command -v curl      >/dev/null 2>&1 || error "curl not found. Please install curl."

step "Verifying AWS credentials..."
aws sts get-caller-identity --output table || error "AWS credentials not configured. Run: aws configure"

# ── Auto-detect your public IP ─────────────────────────────────────────────────
step "Detecting your public IP address..."
YOUR_IP=$(curl -sf https://checkip.amazonaws.com | tr -d '[:space:]')

if [[ -z "$YOUR_IP" ]]; then
  error "Could not detect your public IP. Check your internet connection."
fi

# Basic IPv4 validation
if ! echo "$YOUR_IP" | grep -qE '^([0-9]{1,3}\.){3}[0-9]{1,3}$'; then
  error "Unexpected IP format returned: '$YOUR_IP'. Got an IPv6 or invalid address?"
fi

YOUR_IP_CIDR="${YOUR_IP}/32"
info "Your public IP: ${YOUR_IP_CIDR}"

# ── tfvars setup ──────────────────────────────────────────────────────────────
if [[ ! -f "$TF_DIR/terraform.tfvars" ]]; then
  warn "terraform.tfvars not found — copying from example."
  cp "$TF_DIR/terraform.tfvars.example" "$TF_DIR/terraform.tfvars"
  info "Created terraform/terraform.tfvars. Edit it to change region/key pair/AZ if needed."
fi

# ── Terraform ─────────────────────────────────────────────────────────────────
cd "$TF_DIR"

step "Initialising Terraform..."
terraform init -upgrade

step "Validating configuration..."
terraform validate

step "Planning deployment (IP: ${YOUR_IP_CIDR})..."
terraform plan \
  -var="your_ip_cidr=${YOUR_IP_CIDR}" \
  -out=tfplan

if [[ "$AUTO_APPROVE" == "--auto-approve" ]]; then
  step "Applying (auto-approved)..."
  terraform apply tfplan
else
  echo ""
  echo -e "${YELLOW}Review the plan above. Press Enter to apply or Ctrl-C to cancel.${NC}"
  read -r
  terraform apply tfplan
fi

rm -f tfplan

echo ""
echo -e "${GREEN}════════════════════════════════════════════════${NC}"
info "Deployment complete! Key outputs:"
echo ""
terraform output
echo -e "${GREEN}════════════════════════════════════════════════${NC}"
echo ""
info "Connect via Session Manager:"
terraform output -raw session_manager_url
echo ""
info "Or SSH (if key pair configured):"
echo "  ssh -i ~/.ssh/<your-key>.pem ubuntu@$(terraform output -raw instance_public_ip)"
echo ""
info "Hermes dashboard (after installing Hermes on the instance):"
terraform output -raw hermes_dashboard_url
echo ""
