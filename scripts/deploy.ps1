# ─────────────────────────────────────────────────────────────────────────────
# deploy.ps1 — One-click deploy for Hermes Agent on AWS
# Platform:  Windows (PowerShell 5.1+ or PowerShell 7+)
# Usage:     .\scripts\deploy.ps1 [-AutoApprove]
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
Write-Step "Checking required tools..."

if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) {
    Write-Err "Terraform not found. Install: https://developer.hashicorp.com/terraform/downloads"
}
if (-not (Get-Command aws -ErrorAction SilentlyContinue)) {
    Write-Err "AWS CLI not found. Install: https://aws.amazon.com/cli/"
}

# ── AWS credentials ────────────────────────────────────────────────────────────
Write-Step "Verifying AWS credentials..."
try {
    aws sts get-caller-identity --output table
} catch {
    Write-Err "AWS credentials not configured. Run: aws configure"
}

# ── Auto-detect public IP ──────────────────────────────────────────────────────
Write-Step "Detecting your public IP address..."
try {
    $YourIP = (Invoke-RestMethod -Uri "https://checkip.amazonaws.com" -UseBasicParsing).Trim()
} catch {
    Write-Err "Could not detect your public IP. Check your internet connection."
}

if ($YourIP -notmatch '^\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}$') {
    Write-Err "Unexpected IP format: '$YourIP'"
}

$YourIPCidr = "$YourIP/32"
Write-Info "Your public IP: $YourIPCidr"

# ── tfvars setup ───────────────────────────────────────────────────────────────
$TfVars        = Join-Path $TfDir "terraform.tfvars"
$TfVarsExample = Join-Path $TfDir "terraform.tfvars.example"

if (-not (Test-Path $TfVars)) {
    Write-Warn "terraform.tfvars not found — copying from example."
    Copy-Item $TfVarsExample $TfVars
    Write-Info "Created terraform\terraform.tfvars. Edit it to change region/key pair/AZ if needed."
}

# ── Terraform ──────────────────────────────────────────────────────────────────
Set-Location $TfDir

Write-Step "Initialising Terraform..."
terraform init -upgrade
if ($LASTEXITCODE -ne 0) { Write-Err "terraform init failed." }

Write-Step "Validating configuration..."
terraform validate
if ($LASTEXITCODE -ne 0) { Write-Err "terraform validate failed." }

Write-Step "Planning deployment (IP: $YourIPCidr)..."
terraform plan -var="your_ip_cidr=$YourIPCidr" -out=tfplan
if ($LASTEXITCODE -ne 0) { Write-Err "terraform plan failed." }

if ($AutoApprove) {
    Write-Step "Applying (auto-approved)..."
    terraform apply tfplan
} else {
    Write-Host ""
    Write-Host "Review the plan above. Press Enter to apply or Ctrl-C to cancel." -ForegroundColor Yellow
    Read-Host | Out-Null
    terraform apply tfplan
}

if ($LASTEXITCODE -ne 0) { Write-Err "terraform apply failed." }

Remove-Item -Force tfplan -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "================================================" -ForegroundColor Green
Write-Info "Deployment complete! Key outputs:"
Write-Host ""
terraform output
Write-Host "================================================" -ForegroundColor Green
Write-Host ""
Write-Info "Connect via Session Manager:"
terraform output -raw session_manager_url
Write-Host ""
Write-Info "Hermes dashboard (after installing Hermes on the instance):"
terraform output -raw hermes_dashboard_url
Write-Host ""
