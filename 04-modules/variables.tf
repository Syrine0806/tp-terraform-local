variable "extra_pages" {
  description = "Pages supplémentaires générées avec le même module (clé = nom du fichier)."
  type = map(object({
    title   = string
    content = optional(string, "")
  }))
  default = {
    about = {
      title   = "À propos"
      content = "<p>TP Terraform réalisé par Syrine Guesmi.</p>"
    }
    contact = {
      title = "Contact"
    }
  }
}
