# Compte rendu – TP Terraform (Infrastructure-as-Code sans cloud)

| | |
|---|---|
| **Étudiante** | Syrine Guesmi |
| **Date de réalisation** | 2 décembre 2026 |
| **Dépôt GitHub** | <https://github.com/Syrine0806/tp-terraform-local> |
| **Environnement** | macOS (Apple Silicon, arm64) · Terraform 1.17.2 · Docker 28.4 (colima) · kind 0.33.0 · kubectl 1.37.3 |

---

## Sommaire

0. [Prérequis et environnement](#0-prérequis-et-environnement)
1. [TP 1 – « Hello World » avec le provider `local`](#tp-1--hello-world-avec-le-provider-local)
2. [TP 2 – Nginx dans Docker](#tp-2--nginx-dans-docker)
3. [TP 3 – Cluster Kubernetes local avec kind](#tp-3--cluster-kubernetes-local-avec-kind)
4. [TP 4 – Modules et variables](#tp-4--modules-et-variables)
5. [TP 5 – Backend d'état partagé (local)](#tp-5--backend-détat-partagé-local)
6. [Bonnes pratiques appliquées](#6-bonnes-pratiques-appliquées)
7. [Difficultés rencontrées et solutions](#7-difficultés-rencontrées-et-solutions)
8. [Nettoyage](#8-nettoyage)
9. [Conclusion](#9-conclusion)

---

## Objectif pédagogique

Manipuler **Terraform sans cloud** :

- Infrastructure-as-Code locale (`local_file`) ;
- conteneurs Docker (`docker_container`) ;
- cluster Kubernetes local (**kind**) ;
- modules, variables et backends.

Le code a été organisé selon les conventions recommandées par HashiCorp : chaque TP est un *root module* indépendant avec `versions.tf` (contraintes de versions), `variables.tf`, `main.tf` et `outputs.tf`.

```
.
├── 01-hello-world/        # TP1 – provider local
├── 02-docker-nginx/       # TP2 – nginx dans Docker (+ templates/)
├── 03-kind-k8s/           # TP3 – Deployment + Service sur kind (+ kind-config.yaml)
├── 04-modules/            # TP4 – module static-web réutilisable
│   └── modules/static-web/
├── 05-state-backend/      # TP5 – backend local -> ../shared-state
├── shared-state/          # état partagé (non versionné)
├── docs/screenshots/      # captures de ce compte rendu
└── .github/workflows/     # CI : terraform fmt + validate
```

---

## 0. Prérequis et environnement

Tous les outils étaient déjà installés (Homebrew). Vérification des versions :

![Versions des outils](docs/screenshots/00-versions.png)

> **Remarque** : Docker est fourni par **colima** ; le socket n'est donc pas `/var/run/docker.sock`. Le provider Docker lit la variable `DOCKER_HOST`, que j'ai exportée à partir du contexte Docker actif :
> `export DOCKER_HOST="$(docker context inspect -f '{{.Endpoints.docker.Host}}')"`

---

## TP 1 – « Hello World » avec le provider `local`

**But** : créer un simple fichier texte depuis Terraform.

### Code

`01-hello-world/versions.tf`

```hcl
terraform {
  required_version = ">= 1.5"

  required_providers {
    local = {
      source  = "hashicorp/local" # emplacement du plugin dans le registry
      version = "~> 2.5"          # ~> = « compatible 2.x » (>= 2.5, < 3.0)
    }
  }
}
```

`01-hello-world/main.tf`

```hcl
resource "local_file" "hello" {
  filename        = "${path.module}/hello.txt" # path.module = dossier du .tf
  content         = "${var.message}\n"
  file_permission = "0644"
}
```

Par rapport à l'énoncé, le message est sorti dans une **variable validée** (`variables.tf`), et deux **outputs** documentés (`file_path`, `content_sha256`) sont exposés.

### Réalisation

`terraform init` télécharge le provider `hashicorp/local` (v2.9.1) et crée le fichier `.terraform.lock.hcl` :

![TP1 – terraform init](docs/screenshots/01a-init.png)

`terraform fmt -check` et `terraform validate` contrôlent le style et la syntaxe, puis `terraform plan` (dry-run) annonce **1 ressource à créer** :

![TP1 – validate et plan](docs/screenshots/01b-validate-plan.png)

`terraform apply` crée le fichier ; `cat hello.txt` confirme son contenu et `terraform state list` montre la ressource suivie dans l'état :

![TP1 – apply](docs/screenshots/01c-apply.png)

`terraform destroy` supprime le fichier : Terraform gère tout le cycle de vie de la ressource.

![TP1 – destroy](docs/screenshots/01d-destroy.png)

---

## TP 2 – Nginx dans Docker

**But** : déployer un conteneur nginx accessible en HTTP sur la machine locale.

### Code (extrait de `02-docker-nginx/main.tf`)

```hcl
provider "docker" {} # utilise DOCKER_HOST ou le socket local

resource "docker_image" "nginx" {
  name         = var.nginx_image        # "nginx:1.27-alpine" (tag figé)
  keep_locally = false
}

resource "docker_container" "nginx" {
  name    = var.container_name
  image   = docker_image.nginx.image_id # dépendance implicite
  restart = "unless-stopped"

  ports {
    internal = 80
    external = var.external_port        # 8080 par défaut
    ip       = "127.0.0.1"
  }

  upload {                              # page d'accueil générée
    file    = "/usr/share/nginx/html/index.html"
    content = templatefile("${path.module}/templates/index.html.tftpl", { ... })
  }

  healthcheck {
    test     = ["CMD", "wget", "-q", "--spider", "http://127.0.0.1/"]
    interval = "10s"
    timeout  = "3s"
    retries  = 3
  }
  wait = true                           # attend l'état « healthy »
}
```

Améliorations par rapport à l'énoncé :

- image **taguée** `nginx:1.27-alpine` au lieu de `nginx:latest` (déploiement reproductible), avec une règle de validation qui refuse `:latest` ;
- port exposé paramétrable (`external_port`, validé entre 1024 et 65535) et lié à `127.0.0.1` uniquement ;
- **healthcheck** et `wait = true` : `apply` ne se termine qu'une fois nginx réellement opérationnel ;
- page d'accueil générée avec `templatefile()`.

### Réalisation

![TP2 – init et validate](docs/screenshots/02a-init.png)

Le port **8080** était déjà occupé sur ma machine par un autre projet. Grâce à la variable, je n'ai pas eu à modifier le code : j'ai simplement passé `-var external_port=8081`. Le plan est enregistré dans un fichier (`-out=tfplan`) pour appliquer **exactement** ce qui a été relu :

![TP2 – plan](docs/screenshots/02b-plan.png)

![TP2 – apply du plan enregistré](docs/screenshots/02c-apply.png)

**Test** : le conteneur est `healthy`, nginx répond `200 OK` :

![TP2 – tests](docs/screenshots/02d-test.png)

![TP2 – page servie dans le navigateur](docs/screenshots/02e-browser-framed.png)

**Idempotence** : un second `plan` ne propose aucun changement, car l'infrastructure réelle correspond à la configuration :

![TP2 – idempotence](docs/screenshots/02f-idempotence.png)

Destruction : le conteneur et l'image sont supprimés (`keep_locally = false`).

![TP2 – destroy](docs/screenshots/02g-destroy.png)

---

## TP 3 – Cluster Kubernetes local avec kind

**But** : utiliser le provider `kubernetes` sur un cluster **kind** et y déployer nginx.

### 3.1 Création du cluster (hors Terraform)

Le cluster est décrit dans `03-kind-k8s/kind-config.yaml` (versionné et reproductible) :

```yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: tf-lab
nodes:
  - role: control-plane
```

kind lance **1 conteneur Docker = 1 nœud Kubernetes** ; l'API server écoute sur `127.0.0.1:<port>`.

![TP3 – kind create cluster](docs/screenshots/03a-kind-create.png)

D'autres clusters existaient sur la machine, et le contexte *courant* de kubectl pointait sur un autre cluster (`kind-lab4`). C'est pourquoi le provider Terraform fixe explicitement `config_context = "kind-tf-lab"`, et pourquoi toutes les commandes `kubectl` passent `--context kind-tf-lab` :

![TP3 – contextes et nœud](docs/screenshots/03b-nodes.png)

### 3.2 Code Terraform (extrait de `03-kind-k8s/main.tf`)

```hcl
provider "kubernetes" {
  config_path    = var.kubeconfig_path # ~/.kube/config (généré par kind)
  config_context = var.kube_context    # "kind-tf-lab" : jamais le contexte courant implicite
}

resource "kubernetes_namespace_v1" "lab" { ... }       # namespace dédié "tf-lab"

resource "kubernetes_deployment_v1" "web" {
  metadata {
    name      = "nginx"
    namespace = kubernetes_namespace_v1.lab.metadata[0].name
    labels    = local.app_labels
  }

  spec {
    replicas = var.replicas # 2 (validé entre 1 et 10)
    # selector + template { metadata { labels } spec { ... } }
      container {
        name  = "nginx"
        image = var.nginx_image # nginx:1.27-alpine
        port {
          name           = "http"
          container_port = 80
        }
        resources {
          requests = { cpu = "50m", memory = "32Mi" }
          limits   = { cpu = "200m", memory = "128Mi" }
        }
        readiness_probe { http_get { path = "/", port = "http" } ... }
        liveness_probe  { http_get { path = "/", port = "http" } ... }
      }
  }
}

resource "kubernetes_service_v1" "web" { ... }          # Service ClusterIP port 80
```

Améliorations par rapport à l'énoncé : ressources `*_v1` (les ressources sans suffixe sont dépréciées), **namespace dédié**, **requests/limits**, **probes** readiness/liveness, labels standards `app.kubernetes.io/*`, plus un **Service** pour tester l'accès.

### 3.3 Réalisation

![TP3 – init](docs/screenshots/03c-init.png)

![TP3 – plan](docs/screenshots/03d-plan.png)

L'`apply` attend que le rollout du Deployment soit terminé. Il a pris environ 4 min 30 parce que la VM Docker était très chargée pendant le téléchargement de l'image :

![TP3 – apply](docs/screenshots/03e-apply.png)

**Vérification** : Deployment `2/2`, deux pods `Running`, Service créé ; nginx répond via `kubectl port-forward` :

![TP3 – vérification](docs/screenshots/03f-verify.png)

Destruction, puis suppression du cluster kind :

![TP3 – destroy et suppression du cluster](docs/screenshots/03g-destroy.png)

---

## TP 4 – Modules et variables

**But** : factoriser du code dans un module réutilisable.

### Code

`modules/static-web/variables.tf`

```hcl
variable "filename" {
  description = "Nom du fichier HTML, sans extension."
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*$", var.filename))
    error_message = "filename : minuscules, chiffres et tirets uniquement (sans extension)."
  }
}

variable "title" {
  description = "Titre de la page (balise <h1>)."
  type        = string
}

variable "content" {
  description = "Contenu HTML optionnel placé sous le titre."
  type        = string
  default     = ""
}

variable "output_dir" {
  description = "Dossier de destination (passé explicitement par l'appelant)."
  type        = string
}
```

`modules/static-web/main.tf`

```hcl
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
```

`04-modules/main.tf`

```hcl
module "home" {                    # appel demandé par l'énoncé
  source     = "./modules/static-web"
  filename   = "index"
  title      = "Bienvenue dans le module"
  output_dir = local.site_dir
}

module "pages" {                   # même module réutilisé N fois
  source   = "./modules/static-web"
  for_each = var.extra_pages       # { about = {...}, contact = {...} }

  filename   = each.key
  title      = each.value.title
  content    = each.value.content
  output_dir = local.site_dir
}
```

Améliorations par rapport à l'énoncé :

- le module n'utilise plus `path.cwd`, qui dépend du dossier depuis lequel on lance Terraform : le dossier de sortie est passé explicitement (`output_dir`) ;
- variables **documentées et validées**, `versions.tf` et **README** propres au module ;
- démonstration de la réutilisation avec `for_each` (3 pages, un seul module).

### Réalisation

`terraform init` détecte les deux appels de module :

![TP4 – init](docs/screenshots/04a-init.png)

![TP4 – validate et plan](docs/screenshots/04b-validate-plan.png)

![TP4 – apply et fichiers générés](docs/screenshots/04c-apply.png)

**Validation** : une valeur invalide est rejetée dès le `plan`, avant toute modification :

![TP4 – règle de validation](docs/screenshots/04d-validation.png)

![TP4 – destroy](docs/screenshots/04e-destroy.png)

---

## TP 5 – Backend d'état partagé (local)

### Pourquoi ce lab ?

Par défaut, Terraform écrit l'état (`terraform.tfstate`) dans le dossier courant. Pour **partager l'état** avec un collègue, éviter les divergences et simuler un backend distant sans compte cloud, on place l'état dans **un seul fichier partagé** (étape préalable à S3, Consul, Terraform Cloud…).

### Code

`05-state-backend/versions.tf`

```hcl
terraform {
  required_version = ">= 1.5"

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
```

`05-state-backend/main.tf`

```hcl
provider "random" {}

resource "random_pet" "demo" {
  length    = 2   # 2 mots anglais
  separator = "-" # valid-puma, hot-dog, …
}
```

### Réalisation

**4.1 / 4.2 – Préparation et initialisation.** Le dossier `shared-state/` doit exister avant `init`. Terraform enregistre la configuration du backend dans `.terraform/terraform.tfstate`. Contrairement à ce qu'indique l'énoncé, il ne s'agit pas d'un lien symbolique : c'est un fichier de métadonnées qui contient le type de backend et son chemin.

![TP5 – init du backend local](docs/screenshots/05a-init.png)

**4.3 – Plan / Apply.**

![TP5 – apply](docs/screenshots/05b-apply.png)

L'état n'est **pas** écrit dans `05-state-backend/` mais dans `shared-state/`. La lecture avec `jq` donne le nom généré (`key-pug`) :

![TP5 – vérification du state partagé](docs/screenshots/05c-verify.png)

**4.4 – Second développeur.** Depuis un autre terminal, `terraform show` lit le **même fichier d'état** et affiche le même nom ; `plan` ne détecte aucune dérive :

![TP5 – second développeur](docs/screenshots/05d-second-dev.png)

**Test complémentaire : verrouillage (locking).** L'énoncé indique que le backend `local` ne verrouille pas l'état. J'ai vérifié ce point : pendant qu'un premier `terraform apply` était en attente de confirmation (terminal 1), un second `apply` lancé dans le terminal 2 a été **refusé** avec `Error acquiring the state lock`. Le backend `local` pose donc bien un **verrou au niveau du système de fichiers** pendant les opérations d'écriture. Il protège deux processus qui partagent le même disque, mais pas des personnes sur des machines différentes : c'est le rôle d'un backend distant avec verrouillage (S3 avec verrou natif ou DynamoDB, Terraform Cloud, Consul…).

![TP5 – verrouillage de l'état](docs/screenshots/05e-locking.png)

**4.5 – Suppression.** Après `destroy`, le fichier d'état partagé reste présent mais ne contient plus aucune ressource (`"resources": []`) ; Terraform conserve aussi une sauvegarde `terraform.tfstate.backup`.

![TP5 – destroy](docs/screenshots/05f-destroy.png)

### À retenir – concepts clés

| Concept | Explication |
|---|---|
| **State file** | JSON qui décrit la réalité connue de Terraform (IDs, attributs, dépendances). Il peut contenir des secrets : il n'est **jamais** versionné dans Git. |
| **Backend** | Emplacement physique de ce fichier : local, S3, Consul, HTTP, Terraform Cloud… |
| **Backend local** | Stockage sur disque ; idéal pour les tests ou la CI. Il verrouille l'état au niveau du système de fichiers (démontré ci-dessus), mais ne permet pas de collaborer à plusieurs machines. |
| **Locking** | Empêche deux `apply` simultanés de corrompre l'état (`-lock-timeout` pour attendre, `force-unlock` en dernier recours). |
| **Remote backend** | Étape suivante : S3 (+ verrou), Terraform Cloud… pour une source de vérité unique et partagée. |
| **Refresh** | `terraform refresh` est **déprécié** ; on utilise `terraform apply -refresh-only` pour relire la réalité et mettre l'état à jour (par exemple après une modification manuelle). |

---

## 6. Bonnes pratiques appliquées

| Domaine | Pratique |
|---|---|
| **Structure** | Un root module par TP, fichiers séparés `versions.tf` / `variables.tf` / `main.tf` / `outputs.tf`. |
| **Versions** | `required_version >= 1.5`, providers contraints avec `~>`. Fichiers `.terraform.lock.hcl` **versionnés**, avec les empreintes de linux, macOS et windows (`terraform providers lock -platform=…`) pour que tout le monde obtienne les mêmes binaires. |
| **Git** | `.gitignore` : `.terraform/`, `*.tfstate*`, `*.tfvars` (sauf `*.example`), plans et fichiers générés exclus. |
| **Variables** | Typées, avec `description`, valeurs par défaut sûres et blocs `validation`. Exemple de surcharge fourni dans `terraform.tfvars.example`. |
| **Outputs** | Documentés ; ils exposent l'information utile (URL, commande `port-forward`, chemins…). |
| **Workflow** | `fmt` → `validate` → `plan -out=tfplan` → `apply tfplan` → vérification → `destroy`. |
| **Docker** | Image taguée (pas de `:latest`), port lié à `127.0.0.1`, healthcheck + `wait`, labels. |
| **Kubernetes** | `config_context` figé, namespace dédié, ressources `_v1`, requests/limits, probes, labels `app.kubernetes.io/*`. |
| **Modules** | Aucune dépendance au répertoire courant (`output_dir` explicite), README, réutilisation avec `for_each`. |
| **CI** | Workflow GitHub Actions `.github/workflows/terraform.yml` : `terraform fmt -check -recursive` et `terraform validate` (avec `init -backend=false`) pour chaque TP. |

---

## 7. Difficultés rencontrées et solutions

| Problème | Cause | Solution |
|---|---|---|
| Le provider Docker ne trouvait pas le démon | Docker fourni par **colima** (socket `~/.colima/default/docker.sock`) | `export DOCKER_HOST=$(docker context inspect -f '{{.Endpoints.docker.Host}}')` |
| Port 8080 déjà utilisé | Un autre projet occupait déjà ce port | Port rendu paramétrable : `-var external_port=8081`, sans modifier le code |
| Le contexte kubectl courant pointait sur un autre cluster (`kind-lab4`) | Plusieurs clusters kind présents sur la machine | `config_context = "kind-tf-lab"` dans le provider et `--context` explicite pour kubectl |
| `TLS handshake timeout` sur l'API kind pendant quelques minutes, apply lent (4 min 30) | VM Docker (4 CPU / 6 Go) saturée par d'autres conteneurs | Attente du retour à la normale, puis vérification ; l'`apply` s'était terminé correctement |

---

## 8. Nettoyage

Toutes les ressources créées ont été détruites avec `terraform destroy`, et le cluster a été supprimé avec `kind delete cluster --name tf-lab` (captures ci-dessus).

Je n'ai volontairement **pas** exécuté `docker system prune -f` ni `rm -rf terraform-local-tp/` :

- `docker system prune` aurait aussi supprimé les conteneurs arrêtés et les images d'autres projets présents sur la machine ;
- le dossier du TP est conservé, puisqu'il constitue le dépôt Git rendu.

Un nettoyage ciblé suffit : `terraform destroy` dans chaque dossier, puis `kind delete cluster --name tf-lab`.

---

## 9. Conclusion

Ce TP m'a permis de manipuler les briques essentielles de Terraform sans aucun compte cloud :

- le **cycle de vie** `init → plan → apply → destroy` et l'**idempotence** (un second `plan` ne propose aucun changement) ;
- des **providers** variés (`local`, `docker`, `kubernetes`, `random`) qui pilotent des systèmes très différents avec le même langage HCL ;
- la **factorisation** du code avec des modules et des variables validées ;
- le rôle central du **state** et des **backends**, y compris le verrouillage, que j'ai testé sur le backend local.

L'étape suivante serait un backend distant avec verrouillage (S3 ou Terraform Cloud) et une CI qui exécute automatiquement `terraform plan` sur chaque pull request.
