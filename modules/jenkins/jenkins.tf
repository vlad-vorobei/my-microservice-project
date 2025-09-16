resource "kubernetes_namespace" "jenkins" {
  metadata {
    name = var.jenkins_namespace
  }
}

resource "helm_release" "jenkins" {
  name       = "jenkins"
  repository = "https://charts.jenkins.io"
  chart      = "jenkins"
  version    = "5.1.9"
  namespace  = kubernetes_namespace.jenkins.metadata[0].name

  set {
    name  = "controller.adminUser"
    value = var.jenkins_admin_user
  }

  set {
    name  = "controller.adminPassword"
    value = var.jenkins_admin_password
  }

  set {
    name  = "controller.serviceType"
    value = "LoadBalancer"
  }

  set {
    name  = "persistence.enabled"
    value = "true"
  }

  set {
    name  = "persistence.size"
    value = "8Gi"
  }

  set {
    name  = "controller.installPlugins[0]"
    value = "kubernetes:4029.v5712230ccb_f8"
  }

  set {
    name  = "controller.installPlugins[1]"
    value = "workflow-aggregator:596.v8c21c963d92d"
  }

  set {
    name  = "controller.installPlugins[2]"
    value = "git:5.0.0"
  }

  timeout = 600
}

data "kubernetes_service" "jenkins" {
  metadata {
    name      = "jenkins"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }
  
  depends_on = [helm_release.jenkins]
}
