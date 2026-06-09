output "public_ip" {
  description = "Public IPv4 address of the Minecraft server (use this to connect and to run nmap)."
  value       = aws_instance.minecraft.public_ip
}

output "instance_id" {
  description = "EC2 instance ID."
  value       = aws_instance.minecraft.id
}

output "ssh_user" {
  description = "Default SSH user for Amazon Linux 2023."
  value       = "ec2-user"
}

output "private_key_path" {
  description = "Path to the Terraform-generated private key Ansible uses for SSH."
  value       = local_file.private_key.filename
}

output "ssh_command" {
  description = "Convenience SSH command (for debugging only — not used in the demo)."
  value       = "ssh -i ${local_file.private_key.filename} ec2-user@${aws_instance.minecraft.public_ip}"
}
