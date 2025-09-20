# Simple monitoring outputs
output "namespace" {
  description = "Monitoring namespace"
  value       = kubernetes_namespace.monitoring.metadata[0].name
}

output "grafana_service_name" {
  description = "Grafana service name"
  value       = "monitoring-grafana"
}

output "prometheus_service_name" {
  description = "Prometheus service name"
  value       = "monitoring-kube-prometheus-prometheus"
}
