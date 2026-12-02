output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "Public subnet ID"
  value       = aws_subnet.public.id
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.hermes_agent.id
}

output "instance_public_ip" {
  description = "Public IP at apply time — CHANGES on every stop/start (look up the current one in the EC2 console)"
  value       = aws_instance.hermes_agent.public_ip
}

output "ami_id" {
  description = "Ubuntu 24.04 ARM64 AMI used for the instance"
  value       = data.aws_ami.ubuntu_24_04_arm64.id
}

output "ssh_command" {
  description = "SSH command using the IP at apply time (re-check the IP after any stop/start)"
  value       = "ssh -i <your-key>.pem ubuntu@${aws_instance.hermes_agent.public_ip}"
}

output "hermes_dashboard_url" {
  description = "Hermes dashboard URL using the IP at apply time (port 8080)"
  value       = "http://${aws_instance.hermes_agent.public_ip}:8080"
}
