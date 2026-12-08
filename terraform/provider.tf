terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # OPTIONAL: keep state in S3 instead of a local file (use a different key from your other projects).
  # backend "s3" {
  #   bucket       = "YOUR-STATE-BUCKET"
  #   key          = "secure-ubuntu-vpn-lab/terraform.tfstate"
  #   region       = "us-east-1"
  #   use_lockfile = true
  #   encrypt      = true
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {                          # added to every taggable resource
    tags = {
      Project   = "secure-ubuntu-vpn-lab"
      ManagedBy = "terraform"
    }
  }
}
