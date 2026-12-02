variable "container_name" {
  description = "Nom du conteneur nginx."
  type        = string
  default     = "nginx-terraform"
}

variable "nginx_image" {
  description = "Image nginx à déployer (tag figé plutôt que :latest pour un déploiement reproductible)."
  type        = string
  default     = "nginx:1.27-alpine"

  validation {
    condition     = !endswith(var.nginx_image, ":latest") && length(split(":", var.nginx_image)) == 2
    error_message = "Utilise un tag explicite (ex : nginx:1.27-alpine), pas :latest."
  }
}

variable "external_port" {
  description = "Port exposé sur la machine hôte."
  type        = number
  default     = 8080

  validation {
    condition     = var.external_port >= 1024 && var.external_port <= 65535
    error_message = "Le port doit être compris entre 1024 et 65535 (ports non privilégiés)."
  }
}

variable "author" {
  description = "Nom affiché sur la page d'accueil."
  type        = string
  default     = "Syrine Guesmi"
}
