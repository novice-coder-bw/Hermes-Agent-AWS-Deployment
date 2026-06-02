# Deploy Hermes Agent on AWS
<img width="1920" height="1080" alt="Hermes Agent on AWS" src="https://github.com/user-attachments/assets/3f545bcc-d757-439d-a25f-16ef15e633d1" />


A one-click Terraform setup that provisions an EC2 instance on AWS, ready for you to install and run **Hermes Agent** backed by **Amazon Bedrock**.

---

## What Is Hermes Agent?

[Hermes Agent](https://github.com/NousResearch/hermes-agent) is an open-source autonomous AI agent by NousResearch. It can browse the web, write and run code, manage files, and complete multi-step tasks — all powered by a large language model. On AWS, Bedrock provides the model layer (Claude, Llama, Mistral, and more) with IAM-native authentication and no API keys needed.

---

## Architecture

```
Internet
    │
    ▼
Internet Gateway
    │
    ▼
Public Subnet (10.0.1.0/24)
    ├── EC2: hermes-agent  ◄── Public IP + Security Group
    └── NAT Gateway (EIP)
            │
            ▼
    Private Subnet (10.0.2.0/24)
        (reserved for future workloads)
```

**AWS resources created:**

| Resource | Details |
|---|---|
| VPC | `10.0.0.0/16`, DNS enabled |
| Public Subnet | `10.0.1.0/24` |
| Private Subnet | `10.0.2.0/24` |
| Internet Gateway | Attached to VPC |
| NAT Gateway | In public subnet with Elastic IP |
| Route Tables | Public → IGW, Private → NAT GW |
| Security Group | SSH / HTTPS / port 8080 — restricted to your IP |
| IAM Role | `hermes-agent-bedrock-role` |
| EC2 Instance | `t3.small`, Ubuntu 24.04 LTS, 20 GB gp3 |
| VPC Endpoints | SSM, SSMMessages, EC2Messages (for Session Manager) |

---

## Security Group Rules

| Type | Port | Source | Purpose |
|---|---|---|---|
| SSH | 22 | Your IP (auto-detected) | Terminal access |
| HTTPS | 443 | 0.0.0.0/0 | Web access |
| Custom TCP | 8080 | Your IP (auto-detected) | Hermes Web Dashboard |

Your public IP is fetched automatically from `https://checkip.amazonaws.com` at deploy time — you never need to hard-code it.

---

## IAM Role — `hermes-agent-bedrock-role`

The EC2 instance assumes this role at launch. It has two policies:

1. **Bedrock access** (inline) — `InvokeModel`, `InvokeModelWithResponseStream`, `ListFoundationModels`
2. **AmazonSSMManagedInstanceCore** (AWS-managed) — enables Session Manager login without SSH keys

---

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/downloads) >= 1.3
- [AWS CLI](https://aws.amazon.com/cli/) configured (`aws configure`)
- An AWS account with Bedrock foundation models enabled in your region

---

## Quick Start

### 1. Clone the repo

```bash
git clone https://github.com/yeshwanthlm/Deploy-Hermes-Agent-on-AWS.git
cd Deploy-Hermes-Agent-on-AWS
```

### 2. (Optional) Edit config

```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# Edit to change region, AZ, key pair name, etc.
```

### 3. Deploy

**Linux / macOS / WSL2:**
```bash
./scripts/deploy.sh
```

**Windows (PowerShell):**
```powershell
.\scripts\deploy.ps1
```

The deploy script will:
- Verify AWS credentials
- Detect your current public IP automatically
- Run `terraform init` → `validate` → `plan` → `apply`
- Print the instance IP, Session Manager URL, and dashboard URL

---

## Connect to the Instance

**Option A — Session Manager (no key pair needed):**
```bash
aws ssm start-session --target <instance-id> --region us-east-1
```
Or click the Session Manager URL printed at the end of the deploy output.

**Option B — SSH (if you configured a key pair):**
```bash
ssh -i ~/.ssh/your-key.pem ubuntu@<public-ip>
```

---

## Install Hermes Agent on the Instance

Once connected to the EC2 instance, run the official quick install:

**Linux / macOS / WSL2:**
```bash
curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh | bash
source ~/.bashrc
hermes
```

**Windows (native PowerShell — if running Hermes locally instead):**
```powershell
iex (irm https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.ps1)
```

After install, configure Bedrock as the provider:
```bash
hermes model        # select Amazon Bedrock
hermes setup        # full setup wizard
hermes              # start chatting
```

Open the dashboard at `http://<public-ip>:8080`.

---

## Destroy

**Linux / macOS / WSL2:**
```bash
./scripts/destroy.sh
```

**Windows (PowerShell):**
```powershell
.\scripts\destroy.ps1
```

This removes every resource — EC2, VPC, NAT Gateway, IAM role, and all related components. Nothing is left running to incur charges.

---

## Folder Structure

```
.
├── README.md
├── .gitignore
├── scripts/
│   ├── deploy.sh        # Deploy — Linux/macOS/WSL2
│   ├── deploy.ps1       # Deploy — Windows PowerShell
│   ├── destroy.sh       # Destroy — Linux/macOS/WSL2
│   └── destroy.ps1      # Destroy — Windows PowerShell
└── terraform/
    ├── main.tf                    # Provider + Ubuntu 24.04 AMI lookup
    ├── variables.tf               # All input variables
    ├── vpc.tf                     # VPC, subnets, IGW, NAT GW, routes, VPC endpoints
    ├── security_group.tf          # EC2 security group
    ├── iam.tf                     # IAM role, policies, instance profile
    ├── ec2.tf                     # EC2 instance
    ├── outputs.tf                 # Key outputs (IP, URLs, IDs)
    └── terraform.tfvars.example   # Example config — copy to terraform.tfvars
```

---

## Enable Bedrock Models

Before running Hermes, enable models in your AWS account:

1. Open the [Amazon Bedrock console](https://console.aws.amazon.com/bedrock/)
2. Go to **Model access** → **Manage model access**
3. Enable at least one model (e.g., Claude 3 Sonnet or Llama 3)
4. Changes take effect within a few minutes

---

## Cost Estimate

| Resource | Approx. monthly cost |
|---|---|
| EC2 t3.small | ~$15 |
| NAT Gateway | ~$32 + data transfer |
| EBS 20 GB gp3 | ~$1.60 |
| VPC Endpoints (x3) | ~$22 |

> Destroy when not in use to avoid ongoing charges. The NAT Gateway and VPC endpoints are the biggest cost drivers.

---

## Troubleshooting

**Session Manager won't connect**
- Wait 2-3 minutes after launch for the SSM agent to register
- Confirm the IAM instance profile includes `AmazonSSMManagedInstanceCore`
- Check the VPC endpoints for SSM are active

**Bedrock permission denied**
- Confirm the IAM role is attached to the instance
- Confirm the model is enabled in Bedrock Model Access

**Can't reach port 8080**
- Your IP may have changed since deploy — re-run `./scripts/deploy.sh` to update the security group rule with your current IP
- Confirm Hermes is running on port 8080 on the instance

**Windows: execution policy error**
- Run PowerShell as Administrator and execute:
  ```powershell
  Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
  ```
