####################################################################
# Provider « random » : génère des valeurs aléatoires (sans cloud)
####################################################################
provider "random" {}

####################################################################
# Resource : un « pet » = nom aléatoire style « valid-puma »
####################################################################
resource "random_pet" "demo" {
  length    = 2   # 2 mots anglais
  separator = "-" # valid-puma, hot-dog, …
}
