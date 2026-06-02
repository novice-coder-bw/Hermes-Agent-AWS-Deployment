# ─────────────────────────────────────────────
# IAM Role: hermes-agent-bedrock-role
# ─────────────────────────────────────────────

# Trust policy — EC2 and SSM both need to assume this role
data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "hermes_bedrock" {
  name               = "hermes-agent-bedrock-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
  description        = "IAM role for Hermes Agent EC2 - Bedrock access + SSM Session Manager"

  tags = {
    Name    = "hermes-agent-bedrock-role"
    Project = var.project_name
  }
}

# ─────────────────────────────────────────────
# Inline policy: Bedrock access
# ─────────────────────────────────────────────
resource "aws_iam_role_policy" "bedrock_access" {
  name = "hermes-bedrock-policy"
  role = aws_iam_role.hermes_bedrock.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream",
          "bedrock:ListFoundationModels"
        ]
        Resource = "*"
      }
    ]
  })
}

# ─────────────────────────────────────────────
# Attach AWS-managed policy for SSM Session Manager
# ─────────────────────────────────────────────
resource "aws_iam_role_policy_attachment" "ssm_managed" {
  role       = aws_iam_role.hermes_bedrock.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# ─────────────────────────────────────────────
# Instance Profile (wrapper required for EC2)
# ─────────────────────────────────────────────
resource "aws_iam_instance_profile" "hermes_bedrock" {
  name = "hermes-agent-bedrock-role"
  role = aws_iam_role.hermes_bedrock.name

  tags = {
    Name    = "hermes-agent-bedrock-role"
    Project = var.project_name
  }
}
