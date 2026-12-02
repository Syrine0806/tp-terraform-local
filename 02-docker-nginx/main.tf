# Configuration vide = utilise le socket Docker local.
# Si Docker n'écoute pas sur /var/run/docker.sock (colima, rootless…), exporter DOCKER_HOST :
#   export DOCKER_HOST="$(docker context inspect -f '{{.Endpoints.docker.Host}}')"
provider "docker" {}

resource "docker_image" "nginx" {
  name         = var.nginx_image
  keep_locally = false # l'image est supprimée au destroy
}

resource "docker_container" "nginx" {
  name    = var.container_name
  image   = docker_image.nginx.image_id # dépendance implicite vers l'image
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.external_port
    ip       = "127.0.0.1" # n'expose le service que sur la machine locale
  }

  # Page d'accueil personnalisée générée à partir d'un template
  upload {
    file = "/usr/share/nginx/html/index.html"
    content = templatefile("${path.module}/templates/index.html.tftpl", {
      author         = var.author
      container_name = var.container_name
      image          = var.nginx_image
    })
  }

  healthcheck {
    test     = ["CMD", "wget", "-q", "--spider", "http://127.0.0.1/"]
    interval = "10s"
    timeout  = "3s"
    retries  = 3
  }

  # Terraform attend que le conteneur soit « healthy » avant de rendre la main
  wait         = true
  wait_timeout = 60

  labels {
    label = "managed-by"
    value = "terraform"
  }
}
