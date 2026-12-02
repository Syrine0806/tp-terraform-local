locals {
  site_dir = "${path.root}/site"
}

# Appel du module tel que demandé dans l'énoncé
module "home" {
  source = "./modules/static-web"

  filename   = "index"
  title      = "Bienvenue dans le module"
  output_dir = local.site_dir
}

# Réutilisation du même module N fois grâce à for_each
module "pages" {
  source   = "./modules/static-web"
  for_each = var.extra_pages

  filename   = each.key
  title      = each.value.title
  content    = each.value.content
  output_dir = local.site_dir
}
