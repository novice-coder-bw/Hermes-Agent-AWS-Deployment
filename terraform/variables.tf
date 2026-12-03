variable "aws_region" {
  description = "AWS region to deploy resources (must match the backend region unless you edit main.tf)"
  type        = string
  default     = "eu-north-1"
}

variable "project_name" {
  description = "Project name used for tagging and naming resources"
  type        = string
  default     = "hermes-agent"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "availability_zone" {
  description = "Availability zone for the subnet"
  type        = string
  default     = "eu-north-1a"
}

variable "ami_id" {
  description = "Ubuntu 24.04 ARM64 AMI ID for the region. Pinned on purpose (no most_recent lookup) so a new Canonical image never replaces the instance. deploy.sh resolves it once and writes it to terraform.tfvars; override via tfvars or AMI_ID."
  type        = string
  default     = ""

  validation {
    condition     = can(regex("^ami-[0-9a-z-]+$", var.ami_id))
    error_message = "ami_id must be set to an AMI ID (ami-...). Run ./scripts/deploy.sh (it resolves and pins one) or set ami_id in terraform.tfvars."
  }
}

variable "instance_type" {
  description = "EC2 instance type (ARM64 / Graviton)"
  type        = string
  default     = "t4g.small"
}

variable "volume_size" {
  description = "Root EBS volume size in GB"
  type        = number
  default     = 20
}

variable "key_pair_name" {
  description = "Name of an existing EC2 key pair — required, SSH (Termius) is the only way in"
  type        = string

  validation {
    condition     = length(var.key_pair_name) > 0
    error_message = "key_pair_name is required. Create a key pair in the EC2 console first (see README)."
  }
}

variable "your_ip_cidr" {
  description = "CIDR allowed to reach SSH (22) and 8080 — auto-detected by deploy.sh, or pass manually (e.g. 1.2.3.4/32)"
  type        = string
}
