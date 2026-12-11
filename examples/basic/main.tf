# Acme's background workers in Mumbai: one on-demand Graviton instance always, up to two more on Spot.
locals {
  project     = "acme"
  environment = "production"
  owner       = "platform@acme.example"
}

provider "aws" {
  region = "ap-south-1"

  default_tags {
    tags = {
      Project     = local.project
      Environment = local.environment
      Owner       = local.owner
      CostCentre  = "engineering"
      ManagedBy   = "terraform"
    }
  }
}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

module "workers" {
  source = "../.."
  # After publishing: source = "github.com/Cover-Ops/terraform-aws-spot-asg?ref=v0.1.0"

  project     = local.project
  environment = local.environment
  owner       = local.owner
  name        = "workers"
  subnet_ids  = data.aws_subnets.default.ids
}
