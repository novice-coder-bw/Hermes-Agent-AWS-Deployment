terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # S3-only remote state (no DynamoDB locking).
  # The bucket must exist BEFORE `terraform init` — see README.
  # Bucket names are globally unique: change this to your own name.
  backend "s3" {
    bucket = "hermes-agent-tfstate" # user will change to a unique name
    key    = "hermes-agent/terraform.tfstate"
    region = "us-east-1"
  }
}

provider "aws" {
  region = var.aws_region
}

# ─────────────────────────────────────────────
# Data Sources
# ─────────────────────────────────────────────

# Latest Ubuntu 24.04 LTS ARM64 AMI (Graviton / t4g)
data "aws_ami" "ubuntu_24_04_arm64" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-arm64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["arm64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}
