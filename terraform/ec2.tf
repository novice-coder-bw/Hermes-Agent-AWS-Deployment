# ─────────────────────────────────────────────
# EC2 Instance — Hermes Agent (t4g.small, ARM64)
# No IAM role, no Elastic IP: the public IP changes on every stop/start.
# ─────────────────────────────────────────────
resource "aws_instance" "hermes_agent" {
  ami                    = data.aws_ami.ubuntu_24_04_arm64.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.hermes_agent.id]
  key_name               = var.key_pair_name

  # Auto-assigned (non-Elastic) public IP
  associate_public_ip_address = true

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.volume_size
    delete_on_termination = true
    encrypted             = true

    tags = {
      Name    = "${var.project_name}-root-volume"
      Project = var.project_name
    }
  }

  metadata_options {
    # IMDSv2 enforced
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    http_endpoint               = "enabled"
  }

  tags = {
    Name    = var.project_name
    Project = var.project_name
  }

  lifecycle {
    ignore_changes = [associate_public_ip_address]
  }

  depends_on = [aws_internet_gateway.igw]
}
