#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# destroy.sh — Tear down all Hermes Agent AWS resources
# Usage: ./scripts/destroy.sh [--auto-approve]
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$SCRIPT_DIR/../terraform"
AUTO_APPROVE="${1:-}"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }

command -v terraform >/dev/null 2>&1 || error "Terraform not found."
command -v aws       >/dev/null 2>&1 || error "AWS CLI not found."

info "Checking AWS credentials..."
aws sts get-caller-identity --output table || error "AWS credentials not configured."

cd "$TF_DIR"

warn "⚠️  This will DESTROY all AWS resources created by this project."
warn "Resources to be removed: EC2, VPC, Subnets, IGW, NAT GW, IAM Role, Security Groups, VPC Endpoints."
echo ""

if [[ "$AUTO_APPROVE" == "--auto-approve" ]]; then
  info "Destroying (auto-approved)..."
  terraform destroy -auto-approve
else
  echo -e "${YELLOW}Type 'yes' to confirm destruction or Ctrl-C to cancel.${NC}"
  terraform destroy
fi

info "All resources destroyed successfully."
