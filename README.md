# Hermes Agent on AWS — Ultra-Low-Cost Edition

Minimal Terraform setup (default region: **`eu-north-1`**, Stockholm) for running [Hermes Agent](https://github.com/NousResearch/hermes-agent) on a single `t4g.small` (ARM64) EC2 instance, built to stretch a **$100 AWS Free Plan / credit budget to ~5–6 months**.

Designed for a **mobile-only workflow**: Terraform runs from **AWS CloudShell**, you manage the box with **Termius** (SSH) and the **AWS Console** app.

---

## Architecture

```
Internet
   │
Internet Gateway
   │
Public Subnet (10.0.1.0/24)
   └── EC2 t4g.small (Ubuntu 24.04 ARM64, 20 GB gp3)
        ├── SSH 22     ← your IP only
        └── TCP 8080   ← your IP only
```

| Resource | Details |
|---|---|
| VPC | `10.0.0.0/16`, DNS enabled |
| Public subnet | `10.0.1.0/24` |
| Internet Gateway + public route table | Default route to IGW |
| Security group | SSH (22) and Custom TCP (8080) from `your_ip_cidr` only |
| EC2 | `t4g.small`, Ubuntu 24.04 **ARM64** (pinned `ami_id`), 20 GB encrypted gp3, IMDSv2 |
| Terraform state | S3 bucket (no DynamoDB locking) |

**Deliberately not included:** NAT Gateway, Elastic IP, private subnet, VPC endpoints, IAM role / instance profile, Bedrock, Session Manager, HTTPS rule. LLM access uses **external API keys** (Gemini, NVIDIA, etc.) over the instance's normal outbound internet access.

---

## ⚠️ The public IP changes on every stop/start

There is no Elastic IP, so the instance gets a **new public IP every time you stop and start it** (a plain reboot keeps it). This is how the monthly cost stays low.

After each start:
1. Open the **EC2 console** (AWS app) → Instances → copy the new **Public IPv4 address**.
2. Update the host in Termius.
3. Dashboard: `http://<new-ip>:8080`.

`terraform output` shows the IP **at apply time only**, which may be stale. The `ignore_changes = [associate_public_ip_address]` lifecycle rule stops Terraform from trying to "fix" this.

Your **own** IP matters too: the security group only admits `your_ip_cidr`. Mobile carrier IPs change often. If SSH or :8080 stops working, update the two inbound rules in the EC2 console (Security Groups) or re-run `./scripts/deploy.sh --ip <your-ip>`.

---

## Prerequisites (one-time, all doable from the AWS Console / CloudShell)

1. **Create the Terraform state bucket** (Terraform cannot create its own backend). Bucket names are globally unique, so pick your own and put it in `terraform/main.tf` (`backend "s3" { bucket = ... }`):
   ```bash
   aws s3api create-bucket --bucket YOUR-UNIQUE-BUCKET-NAME --region eu-north-1 \
     --create-bucket-configuration LocationConstraint=eu-north-1
   aws s3api put-bucket-versioning --bucket YOUR-UNIQUE-BUCKET-NAME \
     --versioning-configuration Status=Enabled
   ```
   The default `hermes-agent-tfstate` is almost certainly taken — change it. The default region is `eu-north-1` (`eu-north-1a`); if you use another region, edit the backend `region` in `main.tf` plus `aws_region`/`availability_zone` in `terraform.tfvars`.
2. **Create an EC2 key pair** (EC2 console → Key Pairs → Create, type ED25519 or RSA, `.pem`). Download the private key and import it into Termius. Put the key pair's name in `terraform/terraform.tfvars` as `key_pair_name`. SSH is the only way into the instance.
3. **Gemini / NVIDIA (or other) API keys** — keep them handy to configure Hermes on the instance.

---

## Deploy (from AWS CloudShell)

```bash
git clone https://github.com/novice-coder-bw/Hermes-Agent-AWS-Deployment.git
cd Hermes-Agent-AWS-Deployment

# edit the bucket name in terraform/main.tf, then:
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# set key_pair_name (and anything else) in terraform/terraform.tfvars

chmod +x scripts/*.sh   # only needed if the executable bit was lost
./scripts/deploy.sh
```

The script verifies credentials, detects your IP, pins the AMI (below), runs `init → validate → plan → apply`, and prints outputs. Add `--auto-approve` to skip the prompt.

### AMI is pinned (no `most_recent` lookup)

Terraform no longer looks up the newest Ubuntu image, so a new Canonical release can never cause an instance replacement (and disk wipe) on a later apply. The AMI is the `ami_id` variable:

- On the first deploy, `deploy.sh` resolves the current official Ubuntu 24.04 ARM64 AMI for your region from Canonical's public SSM parameter and **writes it into `terraform/terraform.tfvars`**; every later run reuses it.
- To choose it yourself, set `ami_id = "ami-..."` in `terraform.tfvars`, or `export AMI_ID=ami-...` before the first deploy.
- If you lose `terraform.tfvars` (CloudShell reset), copy the instance's current AMI ID from the EC2 console back into it before re-running, otherwise a fresh lookup may pick a newer image and replace the instance — always read the plan.

> **CloudShell IP caveat:** auto-detection returns the IP of *where the script runs* — CloudShell, not your phone. To allow your phone, pass its public IP (visit `checkip.amazonaws.com` in your phone's browser):
> ```bash
> ./scripts/deploy.sh --ip 203.0.113.7
> ```

CloudShell's home directory persists, but `terraform.tfvars` is git-ignored — keep a copy if you reset CloudShell. State lives in S3, so redeploys from a fresh CloudShell work.

---

## Connect with Termius

- Host: the instance's current public IP (EC2 console)
- User: `ubuntu`
- Auth: the `.pem` private key for your key pair

Then install Hermes:

```bash
curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh | bash
source ~/.bashrc
hermes model     # choose your provider (Gemini, NVIDIA, ...) and paste the API key
hermes setup     # full setup wizard
hermes
```

Dashboard: `http://<current-public-ip>:8080` (from the allowed IP only).

---

## Cost Estimate

| Item | Approx. monthly (running 24/7) |
|---|---|
| EC2 `t4g.small` (on-demand; price varies by region, check `eu-north-1`) | ~$12–13 |
| EBS 20 GB gp3 | ~$1.60 |
| Public IPv4 address (in-use) | ~$3.65 |
| **Total** | **~$13–15 (≈$17–18 with the public IPv4 charge)** |

Notes:
- AWS charges for public IPv4 addresses (~$0.005/hr) — this is the line most people miss. Pricing varies; check the current AWS pricing page.
- **Stopping the instance** removes the compute charge (and the public IP charge) but you still pay for the EBS volume (~$1.60/mo). This is the biggest lever for stretching credits.
- Outbound data to LLM APIs is small; the first 100 GB/month of data transfer out is free.
- `t4g.small` has been part of an AWS free-trial offer in some periods — check whether your plan/credits cover it.
- Runway: $100 ÷ ~$15–18 ≈ **5.5–6.5 months** running 24/7; much longer if you stop it when idle.

---

## Destroy

```bash
./scripts/destroy.sh            # add --auto-approve to skip the prompt
```

Removes the EC2 instance (and disk), VPC, subnet, IGW, route table, and security group. The S3 state bucket and key pair are yours and are left alone.

---

## Folder Structure

```
.
├── README.md
├── .gitignore
├── .github/workflows/ci.yml      # Floci-based CI (deploy + destroy against an AWS emulator)
├── scripts/
│   ├── deploy.sh                 # CloudShell / Linux deploy
│   └── destroy.sh                # CloudShell / Linux destroy
└── terraform/
    ├── main.tf                   # Provider + S3 backend
    ├── variables.tf
    ├── vpc.tf                    # VPC, public subnet, IGW, route table
    ├── security_group.tf         # SSH + 8080 from your IP
    ├── ec2.tf                    # t4g.small instance
    ├── outputs.tf
    └── terraform.tfvars.example
```

---

## Troubleshooting

**`terraform init` fails with a bucket error** — the S3 bucket in `main.tf` doesn't exist, belongs to someone else, or is in a different region than the backend `region`.

**SSH times out** — wrong (old) public IP, or your own IP changed. Check the instance's current IP in the EC2 console and that the security group rules match your current IP.

**Permission denied (publickey)** — wrong user (use `ubuntu`) or wrong key; the key must match the `key_pair_name` the instance was launched with.

**Can't reach :8080** — confirm Hermes is actually listening on 8080 on the instance, and your IP matches the security group.

**Instance planned for replacement** — the AMI is pinned, so this means `ami_id` changed (e.g. `terraform.tfvars` was recreated and the AMI re-resolved). Restore the old `ami_id` and review every plan before applying.

---

## CI (Floci emulator)

`.github/workflows/ci.yml` runs on every push. It starts the [Floci](https://github.com/floci-io/floci) AWS emulator (`ghcr.io/floci-io/floci:latest`, port 4566, falling back to `floci/floci:latest` on Docker Hub), uses dummy `test`/`test` credentials, then:

1. creates the versioned S3 state bucket, an EC2 key pair, and a `terraform.tfvars`;
2. generates git-ignored `provider_override.tf` / `backend_override.tf` that redirect the AWS provider and S3 backend to `localhost:4566` (the tracked production config is untouched);
3. runs `./scripts/deploy.sh --ip 203.0.113.10 --auto-approve` and checks the Terraform outputs;
4. runs `./scripts/destroy.sh --auto-approve` and checks that state, VPC and instance are gone.

No real AWS account or AMI catalog is needed — CI passes Floci's `ami-ubuntu2404-arm64` alias as `ami_id`.
