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

# Database outputs (only if database is created)
output "database_endpoint" {
  description = "Database endpoint"
  value       = var.create_database ? module.database[0].endpoint : null
}

output "database_port" {
  description = "Database port"
  value       = var.create_database ? module.database[0].port : null
}

output "database_name" {
  description = "Database name"
  value       = var.create_database ? module.database[0].database_name : null
}


