variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "argocd_namespace" {
  description = "Kubernetes namespace for Argo CD"
  type        = string
  default     = "argocd"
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
