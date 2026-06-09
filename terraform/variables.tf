variable "region" {
  description = "AWS region to deploy into. AWS Academy Learner Lab is typically locked to us-east-1."
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = <<-EOT
    Named AWS CLI profile holding the Learner Lab credentials (access key, secret
    key, and session token). Set to "" to fall back to the environment credential
    chain (used by GitHub Actions).
  EOT
  type        = string
  default     = "minecraft"
}

variable "project_name" {
  description = "Project tag / name prefix applied to created resources."
  type        = string
  default     = "cs312-minecraft"
}

variable "instance_type" {
  description = <<-EOT
    EC2 instance type. Default t3.medium = 2 vCPU / 4 GB RAM, comfortable for the
    Dockerized Minecraft server (MEMORY=2G + OS + Docker overhead) and within the
    Learner Lab size cap (nano..large). Drop to t3.small to save credits, or fall
    back to t2.medium if t3 is unavailable in your region.
  EOT
  type        = string
  default     = "t3.medium"
}

variable "ssh_cidr" {
  description = <<-EOT
    CIDR allowed to reach SSH (port 22). Defaults to 0.0.0.0/0 so the pipeline works
    from anywhere (including CI runners). For better hygiene, set this to your own
    IP, e.g. "203.0.113.10/32".
  EOT
  type        = string
  default     = "0.0.0.0/0"
}

variable "minecraft_port" {
  description = "TCP port exposed for Minecraft Java Edition clients."
  type        = number
  default     = 25565
}

variable "key_name" {
  description = "Name of the EC2 key pair Terraform creates and Ansible uses for SSH."
  type        = string
  default     = "cs312-minecraft-key"
}

variable "private_key_path" {
  description = <<-EOT
    Where Terraform writes the generated private key (PEM). Ansible reads this file
    to connect over SSH. It is gitignored and never committed. Relative to the
    terraform/ directory.
  EOT
  type        = string
  default     = "minecraft_key.pem"
}

variable "use_lab_instance_profile" {
  description = <<-EOT
    Attach the pre-existing AWS Academy "LabInstanceProfile" to the instance. This
    is the only instance profile available in Learner Lab (creating IAM roles is
    denied). It grants SSM access as a non-SSH fallback. Set to false if your lab
    variant denies iam:PassRole for LabRole — the server still runs fine without it.
  EOT
  type        = bool
  default     = true
}

variable "root_volume_size" {
  description = "Root EBS volume size in GiB. The 8 GiB default is too small for the Docker image + world data."
  type        = number
  default     = 20
}
