provider "aws" {
  region = var.region

  # Use a dedicated named profile so the existing [default] profile is left
  # untouched. For AWS Academy Learner Lab, populate the [minecraft] profile in
  # ~/.aws/credentials each session (it includes a short-lived aws_session_token).
  #
  # When running in GitHub Actions, credentials are supplied via the standard
  # AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY / AWS_SESSION_TOKEN environment
  # variables instead. Set var.aws_profile = "" (or -var 'aws_profile=') in CI so
  # the provider falls back to the environment credential chain.
  profile = var.aws_profile != "" ? var.aws_profile : null

  default_tags {
    tags = {
      Project   = var.project_name
      ManagedBy = "Terraform"
    }
  }
}
