# ─────────────────────────────────────────────
# EC2 Instance — Hermes Agent
# ─────────────────────────────────────────────
resource "aws_instance" "hermes_agent" {
  ami                    = data.aws_ami.ubuntu_24_04.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.hermes_agent.id]
  iam_instance_profile   = aws_iam_instance_profile.hermes_bedrock.name

  # Assign a public IP so the instance is reachable directly
  associate_public_ip_address = true

  # Key pair is optional — Session Manager works without it
  key_name = var.key_pair_name != "" ? var.key_pair_name : null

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

  # User-data bootstraps SSM agent + basic tooling
  user_data = base64encode(templatefile("${path.module}/templates/userdata.sh", {
    project_name = var.project_name
  }))

  metadata_options {
    # IMDSv2 enforced — security best practice
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    http_endpoint               = "enabled"
  }

  tags = {
    Name    = var.project_name
    Project = var.project_name
  }

  depends_on = [
    aws_iam_instance_profile.hermes_bedrock,
    aws_internet_gateway.igw
  ]
}
