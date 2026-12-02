resource "local_file" "page" {
  filename        = "${var.output_dir}/${var.filename}.html"
  file_permission = "0644"
  content         = <<-HTML
    <!DOCTYPE html>
    <html lang="fr">
    <head><meta charset="utf-8"><title>${var.title}</title></head>
    <body>
      <h1>${var.title}</h1>
      ${var.content}
    </body>
    </html>
  HTML
}
