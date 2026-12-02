output "container_id" {
  description = "Identifiant du conteneur Docker."
  value       = docker_container.nginx.id
}

output "url" {
  description = "URL d'accès à nginx."
  value       = "http://localhost:${var.external_port}"
}
