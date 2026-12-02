# « resource » : un objet dont Terraform gère le cycle de vie (create / update / delete)
resource "local_file" "hello" {
  filename        = "${path.module}/hello.txt" # path.module = dossier du .tf
  content         = "${var.message}\n"
  file_permission = "0644"
}
