#!/usr/bin/env bash
#
# run.sh — one command to set up (or tear down) the Minecraft server.
#
#   ./run.sh deploy     Provision with Terraform, configure with Ansible, check with nmap.
#   ./run.sh destroy    Remove everything Terraform created.
#   ./run.sh verify     Just run the nmap check against the running server.
#
# Before running: install terraform, aws, ansible, and nmap, and put your AWS
# Academy Learner Lab credentials in the [minecraft] profile of ~/.aws/credentials
# (see the README). Run this from the repository root.

# Stop immediately if any command fails.
set -e

# The AWS profile and Minecraft port we use throughout.
AWS_PROFILE=minecraft
PORT=25565

# Read the command (default to "deploy" if none was given).
COMMAND="${1:-deploy}"

# Let Ansible connect to a brand-new server without an interactive
# "are you sure you want to connect?" SSH prompt.
export ANSIBLE_HOST_KEY_CHECKING=False


# ---------------------------------------------------------------------------
# deploy: build the server from scratch
# ---------------------------------------------------------------------------
if [ "$COMMAND" = "deploy" ]; then

  echo "==> Step 1: Checking that your AWS credentials work"
  aws sts get-caller-identity --profile "$AWS_PROFILE"

  echo "==> Step 2: Provisioning AWS resources with Terraform"
  terraform -chdir=terraform init
  terraform -chdir=terraform apply -auto-approve -var "aws_profile=$AWS_PROFILE"

  echo "==> Step 3: Building the Ansible inventory from Terraform's outputs"
  # Ask Terraform for the values we need and save them in variables.
  PUBLIC_IP=$(terraform -chdir=terraform output -raw public_ip)
  SSH_USER=$(terraform -chdir=terraform output -raw ssh_user)
  KEY_PATH=$(terraform -chdir=terraform output -raw private_key_path)

  # Turn the key path into a full (absolute) path so Ansible can find it no
  # matter which directory it runs from. Terraform writes the key inside the
  # terraform/ folder, so we look for it there.
  KEY_FULL_PATH=$(realpath "terraform/$KEY_PATH")

  # Write the inventory file that tells Ansible which server to configure.
  echo "[minecraft]" > ansible/inventory.ini
  echo "$PUBLIC_IP ansible_user=$SSH_USER ansible_ssh_private_key_file=$KEY_FULL_PATH" >> ansible/inventory.ini
  echo "Inventory written for $PUBLIC_IP"

  echo "==> Step 4: Configuring the server with Ansible (installs Docker + Minecraft)"
  ansible-galaxy collection install -r ansible/requirements.yml
  ansible-playbook -i ansible/inventory.ini ansible/site.yml

  echo "==> Step 5: Verifying the Minecraft port is open with nmap"
  echo "    (the server may need 1-2 minutes to finish generating the world)"
  nmap -sV -Pn -p "T:$PORT" "$PUBLIC_IP"

  echo "==> Done! Connect from Minecraft Java: Multiplayer -> Add Server -> $PUBLIC_IP"


# ---------------------------------------------------------------------------
# destroy: remove everything
# ---------------------------------------------------------------------------
elif [ "$COMMAND" = "destroy" ]; then

  echo "==> Destroying all AWS resources with Terraform"
  terraform -chdir=terraform destroy -auto-approve -var "aws_profile=$AWS_PROFILE"
  rm -f ansible/inventory.ini
  echo "==> Done. Everything has been removed."


# ---------------------------------------------------------------------------
# verify: just run the nmap check
# ---------------------------------------------------------------------------
elif [ "$COMMAND" = "verify" ]; then

  PUBLIC_IP=$(terraform -chdir=terraform output -raw public_ip)
  echo "==> Checking the Minecraft port on $PUBLIC_IP"
  echo "==> Running nmap -sV -Pn -p T:$PORT $PUBLIC_IP"
  nmap -sV -Pn -p "T:$PORT" "$PUBLIC_IP"


# ---------------------------------------------------------------------------
# anything else: show usage
# ---------------------------------------------------------------------------
else
  echo "Usage: bash ./run.sh [deploy|destroy|verify]"
  exit 1
fi
