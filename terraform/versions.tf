terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }

  # State is kept locally (terraform.tfstate, gitignored). This is the simplest
  # choice for a single-operator class project and lets us run `terraform destroy`
  # cleanly from one machine.
  #
  # Source: https://docs.github.com/en/actions/reference/security/secure-use
  # NOTE on GitHub Actions: ephemeral CI runners do not persist local state
  # between runs, so the CI pipeline treats each run as a fresh apply-and-verify.
  # To make CI runs re-runnable you would add a remote S3 backend, e.g.:
  #
  #   backend "s3" {
  #     bucket       = "your-tf-state-bucket"
  #     key          = "cs312-minecraft/terraform.tfstate"
  #     region       = "us-east-1"
  #     use_lockfile = true   # S3-native locking (no DynamoDB table required)
  #   }
  #
  # This is left commented out because AWS Academy Learner Lab adds setup friction
  # (and DynamoDB-based locking may be denied); it is out of scope for the demo.
}
