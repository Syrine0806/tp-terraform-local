variable "message" {
  description = "Texte écrit dans le fichier hello.txt."
  type        = string
  default     = "Bonjour depuis Terraform !"

  validation {
    condition     = length(trimspace(var.message)) > 0
    error_message = "Le message ne peut pas être vide."
  }
}
