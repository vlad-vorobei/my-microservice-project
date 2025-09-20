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

# S3 Backend Module
module "s3_backend" {
  source = "./modules/s3-backend"

  bucket_name = var.s3_bucket_name
  table_name  = "terraform-locks"
  tags = {
    Environment = "lesson-7"
    Project     = "microservice"
  }
}

# VPC Module
module "vpc" {
  source = "./modules/vpc"

  vpc_name           = "lesson-7-vpc"
  vpc_cidr_block     = var.vpc_cidr
  availability_zones = var.availability_zones
  public_subnets     = var.public_subnet_cidrs
  private_subnets    = var.private_subnet_cidrs
  tags = {
    Environment = "lesson-7"
    Project     = "microservice"
  }
}

# Variables
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-west-2"
}

variable "s3_bucket_name" {
  description = "Name of the S3 bucket for Terraform state"
  type        = string
  default     = "super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "List of availability zones"
  type        = list(string)
  default     = ["us-west-2a", "us-west-2b"]
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.20.0/24"]
}
