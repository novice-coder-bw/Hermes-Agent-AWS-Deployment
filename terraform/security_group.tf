# ─────────────────────────────────────────────
# Security Group for the Hermes Agent EC2
# ─────────────────────────────────────────────
resource "aws_security_group" "hermes_agent" {
  name        = "${var.project_name}-sg"
  description = "Security group for Hermes Agent EC2 instance"
  vpc_id      = aws_vpc.main.id

  # SSH — your IP only
  ingress {
    description = "Allow SSH from your IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.your_ip_cidr]
  }

  # HTTPS — public web access
  ingress {
    description = "Allow HTTPS from anywhere"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Hermes Web Dashboard — your IP only
  ingress {
    description = "Allow Hermes dashboard from your IP"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [var.your_ip_cidr]
  }

  # All outbound traffic
  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "${var.project_name}-sg"
    Project = var.project_name
  }
}
