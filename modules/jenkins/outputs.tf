output "jenkins_namespace" {
  description = "Jenkins namespace"
  value       = kubernetes_namespace.jenkins.metadata[0].name
}

output "jenkins_url" {
  description = "Jenkins URL"
  value = length(data.kubernetes_service.jenkins.status[0].load_balancer[0].ingress) > 0 ? (
    data.kubernetes_service.jenkins.status[0].load_balancer[0].ingress[0].hostname != "" ?
    "http://${data.kubernetes_service.jenkins.status[0].load_balancer[0].ingress[0].hostname}:8080" :
    "http://${data.kubernetes_service.jenkins.status[0].load_balancer[0].ingress[0].ip}:8080"
  ) : "Jenkins service not ready yet"
}

output "jenkins_admin_user" {
  description = "Jenkins admin username"
  value       = var.jenkins_admin_user
}

output "jenkins_admin_password" {
  description = "Jenkins admin password"
  value       = var.jenkins_admin_password
  sensitive   = true
}
