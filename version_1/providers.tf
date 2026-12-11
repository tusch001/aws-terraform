terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region  = var.awsRegion
  profile = var.useFloci ? "floci" : "learnerlab"

  skip_credentials_validation = var.useFloci
  skip_requesting_account_id  = var.useFloci
  skip_metadata_api_check     = var.useFloci
  skip_region_validation      = var.useFloci

  s3_use_path_style = var.useFloci

  endpoints {
    ec2     = var.useFloci ? var.flociEndpoint : null
    s3      = var.useFloci ? var.flociEndpoint : null
    sts     = var.useFloci ? var.flociEndpoint : null
    iam     = var.useFloci ? var.flociEndpoint : null
    rds     = var.useFloci ? var.flociEndpoint : null
    lambda  = var.useFloci ? var.flociEndpoint : null
    elbv2   = var.useFloci ? var.flociEndpoint : null
    route53 = var.useFloci ? var.flociEndpoint : null
    acm     = var.useFloci ? var.flociEndpoint : null
  }

  default_tags {
    tags = {
      Project = var.projectName
      Owner   = var.owner
    }
  }
}
