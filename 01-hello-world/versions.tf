terraform {
  required_version = ">= 1.5"

  required_providers {
    local = {
      source  = "hashicorp/local" # emplacement du plugin dans le registry
      version = "~> 2.5"          # ~> = « compatible 2.x » (>= 2.5, < 3.0)
    }
  }
}
