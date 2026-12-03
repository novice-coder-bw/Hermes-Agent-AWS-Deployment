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
    region = "eu-north-1"
  }
}

provider "aws" {
  region = var.aws_region
}
