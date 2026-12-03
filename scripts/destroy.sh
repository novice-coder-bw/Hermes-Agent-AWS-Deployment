#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# destroy.sh — Tear down all Hermes Agent AWS resources (run from CloudShell)
# Usage:  ./scripts/destroy.sh [--auto-approve]
# The S3 state bucket is NOT deleted (you created it manually).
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

aws sts get-caller-identity --output table || error "AWS credentials not available."

cd "$TF_DIR"
terraform init -input=false || error "terraform init failed. Check the S3 backend bucket in main.tf."

echo ""
warn "This will DESTROY: EC2 instance (and its 20 GB disk), VPC, subnet, IGW, route table, security group."
warn "Anything stored only on the instance will be lost."
echo ""

# your_ip_cidr, ami_id and key_pair_name are required/validated variables but irrelevant
# for destroy, so dummy values are used for any that terraform.tfvars doesn't provide
# (e.g. after a CloudShell reset).
EXTRA_VARS=(-var="your_ip_cidr=0.0.0.0/32")
if ! grep -qE '^[[:space:]]*ami_id[[:space:]]*=' terraform.tfvars 2>/dev/null; then
  EXTRA_VARS+=(-var="ami_id=ami-destroy-placeholder")
fi
if ! grep -qE '^[[:space:]]*key_pair_name[[:space:]]*=' terraform.tfvars 2>/dev/null; then
  EXTRA_VARS+=(-var="key_pair_name=destroy-placeholder")
fi

if [[ "$AUTO_APPROVE" == "--auto-approve" ]]; then
  terraform destroy "${EXTRA_VARS[@]}" -auto-approve
else
  terraform destroy "${EXTRA_VARS[@]}"
fi

info "All resources destroyed."
