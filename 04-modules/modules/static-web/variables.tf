variable "filename" {
  description = "Nom du fichier HTML, sans extension."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*$", var.filename))
    error_message = "filename : minuscules, chiffres et tirets uniquement (sans extension)."
  }
}

variable "title" {
  description = "Titre de la page (balise <h1>)."
  type        = string
}

variable "content" {
  description = "Contenu HTML optionnel placé sous le titre."
  type        = string
  default     = ""
}

variable "output_dir" {
  description = "Dossier de destination. Passé explicitement par l'appelant plutôt que d'utiliser path.cwd dans le module."
  type        = string
}
