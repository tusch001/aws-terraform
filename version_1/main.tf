resource "terraform_data" "environmentGuard" {
  lifecycle {
    precondition {
      condition = (
        (terraform.workspace == "local" && var.useFloci) ||
        (terraform.workspace == "aws" && !var.useFloci)
      )

      error_message = "Workspace and provider environment do not match."
    }
  }
}
