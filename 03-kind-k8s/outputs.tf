output "namespace" {
  description = "Namespace du TP."
  value       = kubernetes_namespace_v1.lab.metadata[0].name
}

output "deployment" {
  description = "Nom du Deployment."
  value       = kubernetes_deployment_v1.web.metadata[0].name
}

output "port_forward_cmd" {
  description = "Commande pour tester le service depuis la machine locale."
  value       = "kubectl -n ${kubernetes_namespace_v1.lab.metadata[0].name} port-forward svc/${kubernetes_service_v1.web.metadata[0].name} 8082:80"
}
