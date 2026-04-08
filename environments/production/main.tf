terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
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

  eks_oidc_provider_arn = module.compute.eks_oidc_provider_arn
  eks_oidc_provider_url = module.compute.eks_oidc_provider_url
}

module "data" {
  source     = "../../modules/data"
  vpc_id     = module.networking.vpc_id
  subnet_ids = module.networking.public_subnet_ids
  api_sg_id  = module.networking.api_sg_id
}

module "compute" {
  source               = "../../modules/compute"
  vpc_id               = module.networking.vpc_id
  subnet_ids           = module.networking.public_subnet_ids
  eks_cluster_sg_id    = module.networking.eks_cluster_sg_id
  eks_nodes_sg_id      = module.networking.eks_nodes_sg_id
  eks_cluster_role_arn = module.iam.eks_cluster_role_arn
  eks_node_role_arn    = module.iam.eks_node_role_arn
}

module "monitoring" {
  source      = "../../modules/monitoring"
  eks_cluster = module.compute.eks_cluster_name
}
