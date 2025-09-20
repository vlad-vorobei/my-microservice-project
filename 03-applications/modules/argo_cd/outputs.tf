output "argocd_namespace" {
  description = "ArgoCD namespace"
  value       = kubernetes_namespace.argocd.metadata[0].name
}

output "argocd_server_service_name" {
  description = "ArgoCD server service name"
  value       = data.kubernetes_service.argocd_server.metadata[0].name
}

output "argocd_server_port" {
  description = "ArgoCD server port"
  value       = data.kubernetes_service.argocd_server.spec[0].port[0].port
}
