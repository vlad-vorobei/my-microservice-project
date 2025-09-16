output "argocd_namespace" {
  description = "Argo CD namespace"
  value       = kubernetes_namespace.argocd.metadata[0].name
}

output "argocd_url" {
  description = "Argo CD server URL"
  value = length(data.kubernetes_service.argocd_server.status[0].load_balancer[0].ingress) > 0 ? (
    data.kubernetes_service.argocd_server.status[0].load_balancer[0].ingress[0].hostname != "" ?
    "http://${data.kubernetes_service.argocd_server.status[0].load_balancer[0].ingress[0].hostname}" :
    "http://${data.kubernetes_service.argocd_server.status[0].load_balancer[0].ingress[0].ip}"
  ) : "Argo CD service not ready yet"
}

output "argocd_admin_username" {
  description = "Argo CD admin username"
  value       = "admin"
}

output "argocd_admin_password" {
  description = "Argo CD admin password"
  value       = var.argocd_admin_password
  sensitive   = true
}
