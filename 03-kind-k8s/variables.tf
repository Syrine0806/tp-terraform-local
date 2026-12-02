variable "kubeconfig_path" {
  description = "Chemin du kubeconfig (généré par kind)."
  type        = string
  default     = "~/.kube/config"
}

variable "kube_context" {
  description = "Contexte kubeconfig ciblé. Le figer évite de déployer par erreur sur un autre cluster."
  type        = string
  default     = "kind-tf-lab"
}

variable "namespace" {
  description = "Namespace dédié au TP."
  type        = string
  default     = "tf-lab"
}

variable "replicas" {
  description = "Nombre de pods nginx."
  type        = number
  default     = 2

  validation {
    condition     = var.replicas >= 1 && var.replicas <= 10
    error_message = "replicas doit être compris entre 1 et 10."
  }
}

variable "nginx_image" {
  description = "Image nginx (tag figé)."
  type        = string
  default     = "nginx:1.27-alpine"
}
