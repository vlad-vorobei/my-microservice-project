terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Get foundation layer information
data "terraform_remote_state" "foundation" {
  backend = "s3"
  config = {
    bucket = "super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025"
    key    = "01-foundation/terraform.tfstate"
    region = "us-west-2"
  }
}

# Get EKS cluster information from kubernetes layer
data "terraform_remote_state" "kubernetes" {
  backend = "s3"
  config = {
    bucket = "super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025"
    key    = "02-kubernetes/terraform.tfstate"
    region = "us-west-2"
  }
}

# Get EKS cluster auth
data "aws_eks_cluster_auth" "cluster" {
  name = data.terraform_remote_state.kubernetes.outputs.eks_cluster_name
}

# Kubernetes provider
provider "kubernetes" {
  host                   = data.terraform_remote_state.kubernetes.outputs.eks_cluster_endpoint
  cluster_ca_certificate = base64decode(data.terraform_remote_state.kubernetes.outputs.eks_cluster_certificate_authority_data)
  token                  = data.aws_eks_cluster_auth.cluster.token
}

# Helm provider
provider "helm" {
  kubernetes {
    host                   = data.terraform_remote_state.kubernetes.outputs.eks_cluster_endpoint
    cluster_ca_certificate = base64decode(data.terraform_remote_state.kubernetes.outputs.eks_cluster_certificate_authority_data)
    token                  = data.aws_eks_cluster_auth.cluster.token
  }
}

# Jenkins Module
module "jenkins" {
  source = "./modules/jenkins"

  jenkins_namespace      = var.jenkins_namespace
  jenkins_admin_user     = var.jenkins_admin_user
  jenkins_admin_password = var.jenkins_admin_password

  depends_on = [data.terraform_remote_state.kubernetes]
}

# ArgoCD Module
module "argo_cd" {
  source = "./modules/argo_cd"

  argocd_namespace      = var.argocd_namespace
  argocd_admin_password = var.argocd_admin_password
  github_repo_url       = var.github_repo_url

  depends_on = [data.terraform_remote_state.kubernetes]
}

# Variables
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-west-2"
}

variable "jenkins_namespace" {
  description = "Kubernetes namespace for Jenkins"
  type        = string
  default     = "jenkins"
}

variable "jenkins_admin_user" {
  description = "Jenkins admin username"
  type        = string
  default     = "admin"
}

variable "jenkins_admin_password" {
  description = "Jenkins admin password"
  type        = string
  sensitive   = true
}

variable "argocd_namespace" {
  description = "Kubernetes namespace for ArgoCD"
  type        = string
  default     = "argocd"
}

variable "argocd_admin_password" {
  description = "ArgoCD admin password"
  type        = string
  sensitive   = true
}

variable "github_repo_url" {
  description = "GitHub repository URL for ArgoCD"
  type        = string
}

# RDS Database variables
variable "create_database" {
  description = "Whether to create a database (true/false)"
  type        = bool
  default     = false
}

variable "use_aurora" {
  description = "Use Aurora cluster (true) or standard RDS (false)"
  type        = bool
  default     = false
}

variable "db_engine" {
  description = "Database engine (mysql or postgres)"
  type        = string
  default     = "postgres"
}

variable "db_password" {
  description = "Database password"
  type        = string
  sensitive   = true
  default     = "changeme123!"
}

variable "enable_monitoring" {
  description = "Enable Prometheus and Grafana monitoring"
  type        = bool
  default     = false
}

variable "grafana_admin_password" {
  description = "Grafana admin password"
  type        = string
  sensitive   = true
  default     = "admin123"
}

# Simple RDS Database (optional)
module "database" {
  count  = var.create_database ? 1 : 0
  source = "./modules/rds"

  use_aurora     = var.use_aurora
  name_prefix    = "lesson7-db"
  
  engine         = var.db_engine
  engine_version = var.db_engine == "postgres" ? "15.7" : "8.0.35"
  instance_class = var.use_aurora ? "db.r6g.large" : "db.t3.micro"
  
  db_name        = "appdb"
  username       = "dbadmin"
  password       = var.db_password
  
  vpc_id         = data.terraform_remote_state.foundation.outputs.vpc_id
  subnet_ids     = data.terraform_remote_state.foundation.outputs.private_subnet_ids
  
  # Allow access from VPC
  allowed_cidr_blocks = [data.terraform_remote_state.foundation.outputs.vpc_cidr_block]
  
  # Simple configuration for learning
  allocated_storage       = 20
  backup_retention_period = 1
  deletion_protection     = false
  
  tags = {
    Environment = "lesson-7"
    Project     = "microservice"
  }
}

# Simple Monitoring (Prometheus + Grafana)
module "monitoring" {
  count  = var.enable_monitoring ? 1 : 0
  source = "./modules/prometheus"

  grafana_admin_password = var.grafana_admin_password
}


