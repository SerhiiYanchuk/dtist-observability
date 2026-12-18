terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Remote state in S3 (the bucket from Lab 2, a separate key for this project).
  # Bucket and region are passed via: terraform init -backend-config=backend.hcl
  backend "s3" {
    key          = "dtist-observability/terraform.tfstate"
    encrypt      = true
    use_lockfile = true # native S3 state locking (Terraform >= 1.10)
  }
}
