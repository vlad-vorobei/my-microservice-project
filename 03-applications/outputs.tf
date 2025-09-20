# Jenkins outputs
output "jenkins_url" {
  description = "Jenkins URL"
  value       = module.jenkins.jenkins_url
}

output "jenkins_admin_user" {
  description = "Jenkins admin username"
  value       = module.jenkins.jenkins_admin_user
}

output "jenkins_admin_password" {
  description = "Jenkins admin password"
  value       = module.jenkins.jenkins_admin_password
  sensitive   = true
}

# ArgoCD outputs
output "argocd_namespace" {
  description = "ArgoCD namespace"
  value       = module.argo_cd.argocd_namespace
}

output "argocd_server_service_name" {
  description = "ArgoCD server service name"
  value       = module.argo_cd.argocd_server_service_name
}

output "argocd_server_port" {
  description = "ArgoCD server port"
  value       = module.argo_cd.argocd_server_port
}


