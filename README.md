# Deploy Hermes Agent on AWS

A one-click Terraform setup that spins up an EC2 instance running **Hermes Agent** backed by **Amazon Bedrock**, inside a properly structured VPC — ready in minutes.

---

## What Is Hermes Agent?

[Hermes Agent](https://github.com/NousResearch/hermes-agent) is an open-source autonomous AI agent by NousResearch. It can browse the web, write and run code, manage files, and complete multi-step tasks — all powered by a large language model. On AWS, Bedrock provides the model layer (Claude, Llama, Mistral, and more) with IAM-native authentication and no API keys required.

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
        (future workloads)
```

**AWS resources created:**

| Resource | Details |
|---|---|
| VPC | `10.0.0.0/16`, DNS enabled |
| Public Subnet | `10.0.1.0/24` |
| Private Subnet | `10.0.2.0/24` |
| Internet Gateway | Attached to VPC |
| NAT Gateway | In public subnet, EIP attached |
| Route Tables | Public → IGW, Private → NAT |
| Security Group | SSH/HTTPS/8080 restricted |
| IAM Role | `hermes-agent-bedrock-role` |
| EC2 Instance | `t3.small`, Ubuntu 24.04 LTS, 20 GB gp3 |
| VPC Endpoints | SSM, SSMMessages, EC2Messages |

---

## Security Group Rules

| Type | Port | Source | Purpose |
|---|---|---|---|
| SSH | 22 | Your IP | Terminal access |
| HTTPS | 443 | 0.0.0.0/0 | Web access |
| Custom TCP | 8080 | Your IP | Hermes Web Dashboard |

---

## IAM Role — `hermes-agent-bedrock-role`

The EC2 instance assumes this role at launch. It has two policies:

1. **Bedrock access** (inline) — `InvokeModel`, `InvokeModelWithResponseStream`, `ListFoundationModels`
2. **AmazonSSMManagedInstanceCore** (AWS-managed) — enables Session Manager login without SSH keys

---

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/downloads) ≥ 1.3
- [AWS CLI](https://aws.amazon.com/cli/) configured (`aws configure`)
- An AWS account with Bedrock foundation models enabled in your region

---

## Quick Start

### 1. Clone and configure

```bash
git clone <this-repo>
cd Deploy-Hermes-Agent-on-AWS

# Copy the example vars file
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
```

Edit `terraform/terraform.tfvars`:

```hcl
aws_region    = "us-east-1"
your_ip_cidr  = "YOUR_PUBLIC_IP/32"   # get it: curl checkip.amazonaws.com
key_pair_name = ""                     # optional — leave empty to use Session Manager only
```

### 2. Deploy

```bash
./scripts/deploy.sh
```

The script will:
1. Check your AWS credentials
2. Run `terraform init`, `validate`, `plan`
3. Ask for confirmation, then apply

### 3. Connect

**Option A — Session Manager (no key pair needed):**

```bash
aws ssm start-session --target <instance-id> --region us-east-1
```

Or open the URL printed in the deploy output in your browser.

**Option B — SSH:**

```bash
ssh -i ~/.ssh/your-key.pem ubuntu@<public-ip>
```

### 4. Run Hermes Agent

```bash
# On the EC2 instance
hermes-agent --provider bedrock --region us-east-1
```

Open the dashboard at `http://<public-ip>:8080`.

---

## Destroy

```bash
./scripts/destroy.sh
```

This removes every resource created — EC2, VPC, NAT Gateway, IAM role, and all related components. Nothing is left running to incur charges.

---

## Folder Structure

```
.
├── README.md
├── .gitignore
├── scripts/
│   ├── deploy.sh        # One-click deploy
│   └── destroy.sh       # One-click destroy
└── terraform/
    ├── main.tf           # Provider + AMI data source
    ├── variables.tf      # All input variables
    ├── vpc.tf            # VPC, subnets, IGW, NAT, routes, VPC endpoints
    ├── security_group.tf # EC2 security group
    ├── iam.tf            # IAM role, policies, instance profile
    ├── ec2.tf            # EC2 instance
    ├── outputs.tf        # Key outputs (IP, URLs, IDs)
    ├── terraform.tfvars.example
    └── templates/
        └── userdata.sh   # Bootstrap: SSM agent, Node.js, AWS CLI, Hermes
```

---

## Enable Bedrock Models

Before running Hermes, make sure the models you want are enabled in your AWS account:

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
| EIP (while attached) | $0 |
| VPC Endpoints (×3) | ~$22 |
| EBS 20 GB gp3 | ~$1.60 |

> Destroy when not in use to avoid ongoing charges. The NAT Gateway and VPC endpoints are the largest cost drivers.

---

## Troubleshooting

**Session Manager won't connect**
- Wait 2–3 minutes after launch for the SSM agent to register
- Check the EC2 IAM instance profile includes `AmazonSSMManagedInstanceCore`
- Verify the VPC endpoints for SSM are in the same subnet as the instance

**Bedrock permission denied**
- Confirm the IAM role is attached to the instance profile
- Confirm the model is enabled in Bedrock Model Access

**Can't reach port 8080**
- Confirm `your_ip_cidr` in `terraform.tfvars` matches your current public IP
- Hermes must be running on the instance on port 8080
