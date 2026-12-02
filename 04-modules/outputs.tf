output "home_page" {
  description = "Chemin de la page d'accueil."
  value       = module.home.filepath
}

output "extra_pages" {
  description = "Chemins des pages supplémentaires."
  value       = { for name, page in module.pages : name => page.filepath }
}
