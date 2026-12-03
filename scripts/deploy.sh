#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# deploy.sh — Deploy Hermes Agent on AWS (run from AWS CloudShell)
# Usage:  ./scripts/deploy.sh [--auto-approve] [--ip <cidr-or-ip>]
#
# IP handling: by default your public IP is auto-detected. NOTE: in CloudShell
# that is CloudShell's IP, not your phone's. Pass --ip (or set YOUR_IP_CIDR)
# with your phone's public IP if you need to SSH from Termius.
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$SCRIPT_DIR/../terraform"

AUTO_APPROVE=""
YOUR_IP_CIDR="${YOUR_IP_CIDR:-}"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --auto-approve) AUTO_APPROVE="yes"; shift ;;
    --ip)           YOUR_IP_CIDR="${2:?--ip needs a value}"; shift 2 ;;
    *) echo "Unknown argument: $1" >&2; exit 1 ;;
  esac
done

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }
step()  { echo -e "${CYAN}[STEP]${NC}  $*"; }

command -v terraform >/dev/null 2>&1 || error "Terraform not found."
command -v aws       >/dev/null 2>&1 || error "AWS CLI not found."
command -v curl      >/dev/null 2>&1 || error "curl not found."

step "Verifying AWS credentials..."
aws sts get-caller-identity --output table || error "AWS credentials not available."

# ── Allowed CIDR ──────────────────────────────────────────────────────────────
if [[ -z "$YOUR_IP_CIDR" ]]; then
  step "Detecting your public IP address..."
  YOUR_IP=$(curl -sf https://checkip.amazonaws.com | tr -d '[:space:]' || true)
  [[ "$YOUR_IP" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || error "Could not detect a valid IPv4 address (got '$YOUR_IP'). Use --ip."
  YOUR_IP_CIDR="${YOUR_IP}/32"
  warn "Auto-detected ${YOUR_IP_CIDR}. If this is CloudShell's IP, Termius on your phone will be blocked — re-run with --ip <phone-ip>."
elif [[ "$YOUR_IP_CIDR" != */* ]]; then
  YOUR_IP_CIDR="${YOUR_IP_CIDR}/32"
fi
info "Allowed CIDR (SSH + 8080): ${YOUR_IP_CIDR}"

# ── tfvars ────────────────────────────────────────────────────────────────────
TFVARS="$TF_DIR/terraform.tfvars"
if [[ ! -f "$TFVARS" ]]; then
  warn "terraform.tfvars not found — copying from example."
  cp "$TF_DIR/terraform.tfvars.example" "$TFVARS"
  warn "Using key_pair_name from the example. Edit terraform/terraform.tfvars if your key pair has a different name."
fi

REGION=$(sed -nE 's/^[[:space:]]*aws_region[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' "$TFVARS" | head -n1)
REGION="${REGION:-eu-north-1}"
export AWS_DEFAULT_REGION="$REGION"

# ── AMI pinning ───────────────────────────────────────────────────────────────
# The AMI is pinned in terraform.tfvars (no most_recent lookup in Terraform), so a
# newer Ubuntu image can never trigger an instance replacement on a later apply.
# Resolved once: AMI_ID env var wins, otherwise Canonical's public SSM parameter.
if ! grep -qE '^[[:space:]]*ami_id[[:space:]]*=' "$TFVARS"; then
  AMI="${AMI_ID:-}"
  if [[ -z "$AMI" ]]; then
    step "Resolving Ubuntu 24.04 ARM64 AMI for ${REGION} (one-time)..."
    AMI=$(aws ssm get-parameter --region "$REGION" \
      --name /aws/service/canonical/ubuntu/server/24.04/stable/current/arm64/hvm/ebs-gp3/ami-id \
      --query Parameter.Value --output text) || error "Could not resolve AMI. Set ami_id in terraform.tfvars or export AMI_ID."
  fi
  printf '\nami_id = "%s"\n' "$AMI" >> "$TFVARS"
  info "Pinned ami_id = ${AMI} in terraform.tfvars"
else
  info "Using ami_id already pinned in terraform.tfvars"
fi

# ── Terraform ─────────────────────────────────────────────────────────────────
cd "$TF_DIR"

step "Initialising Terraform (S3 backend)..."
terraform init -input=false || error "terraform init failed. Did you create the S3 state bucket named in main.tf? See README."

step "Validating..."
terraform validate

step "Planning..."
terraform plan -var="your_ip_cidr=${YOUR_IP_CIDR}" -out=tfplan

if [[ -z "$AUTO_APPROVE" ]]; then
  echo -e "${YELLOW}Review the plan above. Press Enter to apply or Ctrl-C to cancel.${NC}"
  read -r
fi
terraform apply tfplan
rm -f tfplan

echo ""
info "Deployment complete."
terraform output
echo ""
warn "No Elastic IP: the public IP changes on every stop/start. Get the current one from the EC2 console."
