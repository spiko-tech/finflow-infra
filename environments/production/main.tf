terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket = "finflow-terraform-state"
    key    = "production/terraform.tfstate"
    region = "eu-west-1"
  }
}

provider "aws" {
  region = "eu-west-1"
}

# --- Single account for all environments (no separation) ---

module "networking" {
  source = "../../modules/networking"
}

module "iam" {
  source = "../../modules/iam"
}

module "data" {
  source     = "../../modules/data"
  vpc_id     = module.networking.vpc_id
  subnet_ids = module.networking.public_subnet_ids
  api_sg_id  = module.networking.api_sg_id
}

module "compute" {
  source              = "../../modules/compute"
  vpc_id              = module.networking.vpc_id
  subnet_ids          = module.networking.public_subnet_ids
  api_sg_id           = module.networking.api_sg_id
  db_endpoint         = module.data.db_endpoint
  db_password         = var.db_password
  redis_endpoint      = module.data.redis_endpoint
  ecs_task_role_arn   = module.iam.ecs_task_role_arn
  ecs_execution_role_arn = module.iam.ecs_execution_role_arn
  banking_api_key     = var.banking_api_key
  kyc_api_key         = var.kyc_api_key
}

module "monitoring" {
  source      = "../../modules/monitoring"
  ecs_cluster = module.compute.ecs_cluster_name
}
