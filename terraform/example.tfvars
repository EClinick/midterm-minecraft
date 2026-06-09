# Example Terraform variable overrides.
# Copy to terraform.tfvars and edit, or pass with -var-file=example.tfvars.
# (terraform.tfvars is gitignored; this example file is tracked.)

# AWS region. Learner Lab is typically locked to us-east-1.
region = "us-east-1"

# Named AWS profile holding your Learner Lab credentials.
# Set to "" to use environment variables instead (e.g. in GitHub Actions).
aws_profile = "minecraft"

# Instance size. t3.medium (4 GB) is comfortable; t3.small (2 GB) is cheaper.
instance_type = "t3.medium"

# Restrict SSH to your own IP for better security, e.g. "203.0.113.10/32".
# Default 0.0.0.0/0 allows SSH from anywhere.
ssh_cidr = "0.0.0.0/0"

# Set to false only if your Learner Lab variant denies iam:PassRole for LabRole.
use_lab_instance_profile = true
