#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# destroy.sh — Tear down all Hermes Agent AWS resources
# Platforms: Linux, macOS, WSL2
# Usage:     ./scripts/destroy.sh [--auto-approve]
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$SCRIPT_DIR/../terraform"
AUTO_APPROVE="${1:-}"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }
step()  { echo -e "${CYAN}[STEP]${NC}  $*"; }

command -v terraform >/dev/null 2>&1 || error "Terraform not found."
command -v aws       >/dev/null 2>&1 || error "AWS CLI not found."
command -v curl      >/dev/null 2>&1 || error "curl not found."

step "Verifying AWS credentials..."
aws sts get-caller-identity --output table || error "AWS credentials not configured."

# your_ip_cidr is required by the variable — re-detect it so destroy doesn't
# complain about a missing required variable
step "Detecting your public IP address..."
YOUR_IP=$(curl -sf https://checkip.amazonaws.com | tr -d '[:space:]')
[[ -z "$YOUR_IP" ]] && error "Could not detect your public IP."
YOUR_IP_CIDR="${YOUR_IP}/32"

cd "$TF_DIR"

echo ""
warn "⚠️  This will DESTROY all AWS resources created by this project:"
warn "    EC2, VPC, Subnets, IGW, NAT Gateway, EIP, Route Tables,"
warn "    IAM Role, Security Groups, and VPC Endpoints."
echo ""

if [[ "$AUTO_APPROVE" == "--auto-approve" ]]; then
  step "Destroying (auto-approved)..."
  terraform destroy \
    -var="your_ip_cidr=${YOUR_IP_CIDR}" \
    -auto-approve
else
  echo -e "${YELLOW}Type 'yes' to confirm destruction or Ctrl-C to cancel.${NC}"
  terraform destroy \
    -var="your_ip_cidr=${YOUR_IP_CIDR}"
fi

info "All resources destroyed successfully."
