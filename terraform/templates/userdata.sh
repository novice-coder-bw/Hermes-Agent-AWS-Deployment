#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# Hermes Agent — EC2 Bootstrap Script
# Runs as root on first boot via cloud-init
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

PROJECT="${project_name}"

echo "==> [$PROJECT] Starting bootstrap at $(date)"

# ── System update ─────────────────────────────────────────────────────────────
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get upgrade -y

# ── AWS SSM Agent (required for Session Manager) ──────────────────────────────
# Ubuntu 24.04 may not have SSM agent pre-installed
snap install amazon-ssm-agent --classic || true
systemctl enable snap.amazon-ssm-agent.amazon-ssm-agent.service
systemctl start  snap.amazon-ssm-agent.amazon-ssm-agent.service

# ── Essential tooling ─────────────────────────────────────────────────────────
apt-get install -y \
  curl \
  git \
  unzip \
  jq \
  python3 \
  python3-pip \
  python3-venv \
  build-essential \
  ca-certificates \
  gnupg \
  lsb-release

# ── Node.js 20 LTS (Hermes agent uses Node) ───────────────────────────────────
curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt-get install -y nodejs

# ── AWS CLI v2 ────────────────────────────────────────────────────────────────
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
unzip -q /tmp/awscliv2.zip -d /tmp
/tmp/aws/install
rm -rf /tmp/awscliv2.zip /tmp/aws

# ── Hermes Agent ──────────────────────────────────────────────────────────────
# Install globally via npm
npm install -g hermes-agent 2>/dev/null || true

echo "==> [$PROJECT] Bootstrap complete at $(date)"
echo "==> Instance is ready. Connect via Session Manager or SSH."
