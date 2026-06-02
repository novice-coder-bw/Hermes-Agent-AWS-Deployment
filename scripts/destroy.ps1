# ─────────────────────────────────────────────────────────────────────────────
# destroy.ps1 — Tear down all Hermes Agent AWS resources
# Platform:  Windows (PowerShell 5.1+ or PowerShell 7+)
# Usage:     .\scripts\destroy.ps1 [-AutoApprove]
# ─────────────────────────────────────────────────────────────────────────────
param(
    [switch]$AutoApprove
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$TfDir     = Join-Path $ScriptDir "..\terraform"

function Write-Info  { param($msg) Write-Host "[INFO]  $msg" -ForegroundColor Green  }
function Write-Warn  { param($msg) Write-Host "[WARN]  $msg" -ForegroundColor Yellow }
function Write-Step  { param($msg) Write-Host "[STEP]  $msg" -ForegroundColor Cyan   }
function Write-Err   { param($msg) Write-Host "[ERROR] $msg" -ForegroundColor Red; exit 1 }

# ── Pre-flight checks ──────────────────────────────────────────────────────────
if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) {
    Write-Err "Terraform not found."
}
if (-not (Get-Command aws -ErrorAction SilentlyContinue)) {
    Write-Err "AWS CLI not found."
}

Write-Step "Verifying AWS credentials..."
try {
    aws sts get-caller-identity --output table
} catch {
    Write-Err "AWS credentials not configured. Run: aws configure"
}

# your_ip_cidr is a required variable — detect it so destroy doesn't error
Write-Step "Detecting your public IP address..."
try {
    $YourIP = (Invoke-RestMethod -Uri "https://checkip.amazonaws.com" -UseBasicParsing).Trim()
} catch {
    Write-Err "Could not detect your public IP."
}
$YourIPCidr = "$YourIP/32"

Set-Location $TfDir

Write-Host ""
Write-Warn "This will DESTROY all AWS resources created by this project:"
Write-Warn "  EC2, VPC, Subnets, IGW, NAT Gateway, EIP, Route Tables,"
Write-Warn "  IAM Role, Security Groups, and VPC Endpoints."
Write-Host ""

if ($AutoApprove) {
    Write-Step "Destroying (auto-approved)..."
    terraform destroy -var="your_ip_cidr=$YourIPCidr" -auto-approve
} else {
    Write-Host "Type 'yes' to confirm destruction or Ctrl-C to cancel." -ForegroundColor Yellow
    terraform destroy -var="your_ip_cidr=$YourIPCidr"
}

if ($LASTEXITCODE -ne 0) { Write-Err "terraform destroy failed." }

Write-Info "All resources destroyed successfully."
