output "file_path" {
  description = "Chemin du fichier créé."
  value       = local_file.hello.filename
}

output "content_sha256" {
  description = "Empreinte SHA-256 du contenu (permet de détecter une dérive)."
  value       = local_file.hello.content_sha256
}
