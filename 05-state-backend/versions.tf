####################################################################
# Bloc « terraform » : configuration MÉTA (pas d'infra ici)
####################################################################
terraform {
  required_version = ">= 1.5"

  # Le backend DÉCIDE où est stocké le fichier d'état.
  # Le chemin relatif est résolu depuis le dossier où l'on lance terraform.
  backend "local" {
    path = "../shared-state/terraform.tfstate"
  }

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}
