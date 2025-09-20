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
  name = data.terraform_remote_state.kubernetes.outputs.eks_cluster_id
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


