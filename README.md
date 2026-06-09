# Automated Minecraft Server on AWS (Infrastructure as Code)

## Background

**What we are building.** A single command stands up a Minecraft Java Edition server on AWS and verifies it is reachable. The previous (Part 1) process did all of this by hand in the AWS Console and over SSH; this project replaces that with versioned **Infrastructure as Code (IaC)**.

**How it works.** The pipeline has three stages:

1. **Provision (Terraform).** Creates the AWS resources — an EC2 instance in the
   account's default VPC, a security group opening SSH (22) and Minecraft (25565),
   and an auto-generated SSH key pair. No `user_data` is used, and no IAM roles or VPCs are created.
2. **Configure (Ansible).** Connects over SSH, installs Docker, and deploys the
   Minecraft server as a Docker container (`itzg/minecraft-server`) managed by a
   `systemd` unit.
3. **Verify (nmap).** Confirms the server port is open with
   `nmap -sV -Pn -p T:25565 <public_ip>`.

The Minecraft server runs in **Docker** and its `systemd` unit is designed to both **auto-start on reboot** and **shut down gracefully**. This fixes the improper-shutdown issue I discovered in Part 1 (a hard kill can corrupt the Minecraft world).


## Architecture

The whole pipeline runs from your local machine. The diagram below shows the major steps; it is described fully in the text that follows so the tutorial is clear even if the diagram does not render.

```mermaid
flowchart TD
    subgraph LOCAL["Local machine (WSL Ubuntu)"]
        RUN["./run.sh deploy"]
        TF["1. Terraform<br/>• default VPC lookup (data source)<br/>• security group (22, 25565)<br/>• SSH key pair (generated locally)<br/>• EC2 instance (Amazon Linux 2023)"]
        INV["2. Render inventory.ini<br/>from Terraform outputs"]
        ANS["3. Ansible (over SSH)<br/>• install + enable Docker<br/>• deploy systemd unit<br/>• docker run itzg/minecraft-server"]
        NMAP["4. nmap -sV -Pn -p T:25565"]
        RUN --> TF --> INV --> ANS --> NMAP
    end

    AWS["AWS API"]
    EC2["EC2 instance<br/>(public IP)"]
    CLIENT["Minecraft Java client<br/>connects to public_ip:25565"]

    TF -->|provision| AWS
    AWS --> EC2
    ANS -->|configure| EC2
    NMAP -->|verify| EC2
    EC2 --> CLIENT
```


## Requirements

This project is developed and run from **WSL2 Ubuntu** on Windows, but I believe any linux based OS and macOS will work the same. The following tools must be installed **in the environment you run `./run.sh` from**:

- **[Terraform](https://developer.hashicorp.com/terraform/install)** (tested 1.9+) — provisions the AWS resources.
- **[AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)** (v2) — authenticates to AWS and runs the preflight credential check.
- **[Ansible](https://docs.ansible.com/ansible/latest/installation_guide/intro_installation.html)** (core 2.16+) — configures the instance over SSH.
- **[nmap](https://nmap.org/download.html)** (7.x) — verifies the Minecraft port is open.
- **`bash`, `curl`, `unzip`** — run the orchestration script and the tool installers.

**AWS account.** This project targets the **AWS Academy Learner Lab**. You retrieve short-lived credentials (access key, secret key, **and a session token**) from the Lab's *AWS Details* panel. These credentials rotate every session, so you re-paste them each time you start the lab.

**No special permissions to configure** beyond the Learner Lab defaults — the Terraform code deliberately avoids any action the Lab denies (creating IAM roles/VPCs/Elastic IPs). It uses the default VPC and the pre-existing `LabInstanceProfile`.



## Setup

### 1. Install the tools

Make sure all the tools are installed, and if not go to the corersponding links above to find out how to install them on your linux based OS. 

Verify everything resolves:

```bash
terraform -version && aws --version && ansible --version && nmap --version
```

### 2. Add your AWS Academy credentials

Open the Learner Lab, click **AWS Details → AWS CLI: Show**, and copy the block. Paste it into `~/.aws/credentials` under a **dedicated `[minecraft]` profile**, so modify where it says `[default]` to `[minecraft]`. I did this because I already have an AWS account configured to my PC, and I didn't want to modify it. 

```ini
[minecraft]
aws_access_key_id     = xxxx
aws_secret_access_key = xxx
aws_session_token     = xxx
```

Confirm the credentials work:

```bash
aws sts get-caller-identity --profile minecraft
```



## Running the Pipeline

From the repository root, in WSL:

```bash
bash ./run.sh deploy
```

This single command runs the whole pipeline. The stages it performs, in order:

1. **Preflight**: `aws sts get-caller-identity --profile minecraft` fails fast with a
   clear message if your Learner Lab credentials are missing or expired.
2. **Init**: `terraform -chdir=terraform init` downloads the AWS/TLS providers.
3. **Provision**: `terraform -chdir=terraform apply -auto-approve` creates the security
   group, SSH key pair, and EC2 instance in the default VPC.
4. **Inventory**: reads the instance's public IP and key path from the Terraform outputs
   into `ansible/inventory.ini`.
5. **Configure**: `ansible-playbook -i inventory.ini site.yml` waits for SSH, installs
   Docker, deploys the `systemd` unit, and starts the Minecraft container.
6. **Verify**: `nmap -sV -Pn -p T:25565 <public_ip>` confirms the Minecraft port is open.

The first deploy takes a few minutes (instance boot + Docker image pull + initial
world generation). When it finishes, the nmap output should show:

```
PORT      STATE SERVICE
25565/tcp open  minecraft
```

> If nmap shows `closed`/`filtered` immediately after deploy, wait 1–2 minutes for
> first-time world generation, then run `./run.sh verify` to re-check.



## Connecting to the Server

1. Note the **public IP** printed by the pipeline (also available any time via
   `terraform -chdir=terraform output -raw public_ip`).
2. Open **Minecraft: Java Edition**.
3. Go to **Multiplayer → Add Server**.
4. Enter the public IP as the server address (port 25565 is the default and does
   not need to be specified).
5. Join the server.

You can re-run the required connectivity check at any time:

```bash
bash ./run.sh verify
# or directly:
nmap -sV -Pn -p T:25565 <public_ip>
```


## Tearing Everything Down

```bash
./run.sh destroy
```

This runs `terraform destroy` to remove the instance, security group, and key pair,
and deletes the generated inventory. **Destroy between lab sessions** to avoid
Learner Lab instance-count limits and name collisions on the next deploy.



## Sources

1. AWS for Games Blog — [Setting up a Minecraft Java server on Amazon EC2](https://aws.amazon.com/blogs/gametech/setting-up-a-minecraft-java-server-on-amazon-ec2/)
2. itzg — [`docker-minecraft-server` documentation](https://docker-minecraft-server.readthedocs.io/) and [`STOP_DURATION` / graceful shutdown](https://docker-minecraft-server.readthedocs.io/en/latest/configuration/misc-options/)
3. itzg — [`mc-server-runner`](https://github.com/itzg/mc-server-runner) (SIGTERM handling)
4. AWS — [Find the latest Amazon Linux 2023 AMI via SSM public parameters](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/finding-an-ami-parameter-store.html)
5. HashiCorp — [Terraform AWS provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs), [`tls_private_key`](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/private_key)
6. Ansible — [`wait_for_connection` module](https://docs.ansible.com/ansible/latest/collections/ansible/builtin/wait_for_connection_module.html), [`community.docker` collection](https://docs.ansible.com/ansible/latest/collections/community/docker/)
7. AWS Academy — Learner Lab student guide (credential retrieval, `LabRole`/`LabInstanceProfile`, service restrictions)
8. `systemd` — [`systemd.service` manual](https://www.freedesktop.org/software/systemd/man/latest/systemd.service.html) (`TimeoutStopSec`, `ExecStop`, `Restart`)
