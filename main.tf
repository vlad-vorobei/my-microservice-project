terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = var.bucket_name
  table_name  = "terraform-locks"

  tags = {
    Environment = "lesson-5"
    Project     = "terraform-learning"
  }
}

module "vpc" {
  source             = "./modules/vpc"
  vpc_cidr_block     = "10.0.0.0/16"
  public_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets    = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
  availability_zones = ["us-west-2a", "us-west-2b", "us-west-2c"]
  vpc_name           = "lesson-5-vpc"

  tags = {
    Environment = "lesson-5"
    Project     = "terraform-learning"
  }
}

module "ecr" {
  source       = "./modules/ecr"
  ecr_name     = "lesson-5-ecr"
  scan_on_push = true

  tags = {
    Environment = "lesson-5"
    Project     = "terraform-learning"
  }
}

module "eks" {
  source = "./modules/eks"

  cluster_name        = "lesson-7-eks"
  cluster_version     = "1.30"
  instance_type       = "t3.medium"
  desired_size        = 2
  min_size            = 1
  max_size            = 3

  node_subnet_ids     = module.vpc.private_subnet_ids

  public_subnet_ids   = module.vpc.public_subnet_ids
  private_subnet_ids  = module.vpc.private_subnet_ids
}

module "jenkins" {
  source = "./modules/jenkins"

  cluster_name           = module.eks.cluster_name
  jenkins_admin_password = var.jenkins_admin_password

  depends_on = [module.eks]
}

module "argo_cd" {
  source = "./modules/argo_cd"

  cluster_name          = module.eks.cluster_name
  argocd_admin_password = var.argocd_admin_password
  github_repo_url       = var.github_repo_url

  depends_on = [module.eks]
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-west-2"
}

variable "bucket_name" {
  description = "S3 bucket name for saving tfstate"
  type        = string
  default     = "super-tf-state-bucket-nomad-goit-lesson-5"
}

variable "jenkins_admin_password" {
  description = "Jenkins admin password"
  type        = string
  default     = "admin123"
  sensitive   = true
}

variable "argocd_admin_password" {
  description = "Argo CD admin password"
  type        = string
  default     = "admin123"
  sensitive   = true
}

variable "github_repo_url" {
  description = "GitHub repository URL for the application"
  type        = string
  default     = "https://github.com/vlad-vorobei/my-microservice-project.git"
}