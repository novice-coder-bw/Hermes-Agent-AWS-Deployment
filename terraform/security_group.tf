# ─────────────────────────────────────────────
# Security Group — SSH + Hermes dashboard, your IP only
# ─────────────────────────────────────────────
resource "aws_security_group" "hermes_agent" {
  name        = "${var.project_name}-sg"
  description = "Hermes Agent EC2 - SSH and 8080 from a single CIDR"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH from your IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.your_ip_cidr]
  }

  ingress {
    description = "Hermes dashboard (Custom TCP 8080) from your IP"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [var.your_ip_cidr]
  }

  egress {
    description = "All outbound (external LLM APIs, apt, GitHub)"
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
