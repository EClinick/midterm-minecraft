provider "aws" {
  region = var.region

  # Use a dedicated named profile so the existing [default] profile is left
  # untouched. For AWS Academy Learner Lab, populate the [minecraft] profile in
  # ~/.aws/credentials each session (it includes a short-lived aws_session_token).
  #
  # Setting var.aws_profile = "" (e.g. -var 'aws_profile=') makes the provider
  # fall back to the standard AWS environment variables instead of a profile.
  profile = var.aws_profile != "" ? var.aws_profile : null

  default_tags {
    tags = {
      Project   = var.project_name
      ManagedBy = "Terraform"
    }
  }
}
