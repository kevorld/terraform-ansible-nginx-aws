output "public_ip" {
  description = "Elastic IP of the web server"
  value       = aws_eip.web.public_ip
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.web.id
}

output "ssh_command" {
  description = "SSH command to connect to the instance"
  value       = "ssh -i ~/.ssh/${var.key_name}.pem ec2-user@${aws_eip.web.public_ip}"
}

output "scada_url_https" {
  description = "HTTPS URL of the SCADA dashboard"
  value       = "https://${aws_eip.web.public_ip}"
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}
