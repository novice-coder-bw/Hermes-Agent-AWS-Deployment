output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "Public subnet ID"
  value       = aws_subnet.public.id
}

output "private_subnet_id" {
  description = "Private subnet ID"
  value       = aws_subnet.private.id
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.hermes_agent.id
}

output "instance_public_ip" {
  description = "Public IP address of the Hermes Agent EC2 instance"
  value       = aws_instance.hermes_agent.public_ip
}

output "instance_public_dns" {
  description = "Public DNS name of the EC2 instance"
  value       = aws_instance.hermes_agent.public_dns
}

output "iam_role_arn" {
  description = "ARN of the hermes-agent-bedrock-role"
  value       = aws_iam_role.hermes_bedrock.arn
}

output "ami_id" {
  description = "AMI used for the EC2 instance"
  value       = data.aws_ami.ubuntu_24_04.id
}

output "session_manager_url" {
  description = "AWS Console URL to open a Session Manager session"
  value       = "https://${var.aws_region}.console.aws.amazon.com/systems-manager/session-manager/${aws_instance.hermes_agent.id}"
}

output "hermes_dashboard_url" {
  description = "Hermes web dashboard URL (port 8080)"
  value       = "http://${aws_instance.hermes_agent.public_ip}:8080"
}
