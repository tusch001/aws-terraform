variable "projectName" {
  description = "use open tofu and floci to create a photosharing as much as possible with the cli"
  type        = string
  default     = "aws-terraform"
}

variable "owner" {
  description = "pt041"
  type        = string
  nullable    = false
}

variable "awsRegion" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "useFloci" {
  description = "Use the local AWS emulator"
  type        = bool
  default     = true
}

variable "flociEndpoint" {
  description = "Floci API endpoint"
  type        = string
  default     = "http://localhost:4566"
}
