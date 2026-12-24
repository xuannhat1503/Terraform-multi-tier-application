terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "ap-southeast-1"
}

locals {
  project          = "multi_tier_application_lab"
  vpc_cidr         = "10.1.0.0/16"
  azs              = ["ap-southeast-1a", "ap-southeast-1b", "ap-southeast-1c"]
  private_subnets  = ["10.1.1.0/24", "10.1.2.0/24", "10.1.3.0/24"]
  public_subnets   = ["10.1.4.0/24", "10.1.5.0/24", "10.1.6.0/24"]
  database_subnets = ["10.1.7.0/24", "10.1.8.0/24", "10.1.9.0/24"]
}

module "networking" {
  source           = "./modules/networking"
  project          = local.project
  vpc_cidr         = local.vpc_cidr
  azs              = local.azs
  private_subnets  = local.private_subnets
  public_subnets   = local.public_subnets
  database_subnets = local.database_subnets
}

module "autoscaling" {
  source             = "./modules/autoscaling"
  project            = local.project
  vpc_id             = module.networking.vpc_id
  public_subnet_ids  = module.networking.public_subnet_ids
  private_subnet_ids = module.networking.private_subnet_ids
  lb_sg_id           = module.networking.lb_sg_id
  web_sg_id          = module.networking.web_sg_id
}

module "database" {
  source              = "./modules/database"
  project             = local.project
  database_subnet_ids = module.networking.database_subnet_ids
  db_sg_id            = module.networking.db_sg_id
  engine              = "postgres"
  db_name             = "appdb"
  username            = "dbadmin"
}