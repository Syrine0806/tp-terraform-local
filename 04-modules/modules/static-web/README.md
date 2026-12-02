# Module `static-web`

Génère une page HTML statique avec le provider `hashicorp/local`.

## Entrées

| Nom          | Type   | Défaut | Description                                     |
|--------------|--------|--------|-------------------------------------------------|
| `filename`   | string | –      | Nom du fichier sans extension (`[a-z0-9-]`)     |
| `title`      | string | –      | Titre `<h1>` de la page                         |
| `content`    | string | `""`   | Contenu HTML sous le titre                      |
| `output_dir` | string | –      | Dossier de destination                          |

## Sorties

| Nom        | Description                  |
|------------|------------------------------|
| `filepath` | Chemin du fichier HTML créé  |

## Exemple

```hcl
module "home" {
  source     = "./modules/static-web"
  filename   = "index"
  title      = "Bienvenue dans le module"
  output_dir = "${path.root}/site"
}
```
