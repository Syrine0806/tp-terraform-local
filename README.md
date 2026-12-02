# TP Terraform – Infrastructure-as-Code sans cloud

**Réalisé par : Syrine Guesmi**

Mise en pratique de Terraform en local : provider `local`, conteneurs Docker, cluster Kubernetes **kind**, modules/variables et backend d'état partagé.

📄 Compte rendu détaillé avec captures d'écran : [`COMPTE_RENDU.md`](COMPTE_RENDU.md) (version PDF : [`docs/Compte_rendu_TP_Terraform_Syrine_Guesmi.pdf`](docs/Compte_rendu_TP_Terraform_Syrine_Guesmi.pdf))

## Structure

```
.
├── 01-hello-world/        # TP1 – provider local : fichier texte
├── 02-docker-nginx/       # TP2 – nginx dans Docker (kreuzwerker/docker)
│   └── templates/         #       page d'accueil générée par templatefile()
├── 03-kind-k8s/           # TP3 – Deployment + Service sur un cluster kind
├── 04-modules/            # TP4 – module réutilisable static-web (+ for_each)
│   └── modules/static-web/
├── 05-state-backend/      # TP5 – backend local vers ../shared-state
├── shared-state/          # état partagé (le .tfstate n'est PAS versionné)
├── docs/screenshots/      # captures du compte rendu
└── .github/workflows/     # CI : terraform fmt + validate
```

Chaque TP suit la même convention : `versions.tf` (contraintes), `variables.tf`, `main.tf`, `outputs.tf`.

## Prérequis

| Outil     | Version testée |
|-----------|----------------|
| Terraform | 1.17.2 (>= 1.5 requis) |
| Docker    | 28.4 (colima)  |
| kind      | 0.33.0         |
| kubectl   | 1.37.3         |

> Docker via **colima** / Docker Desktop sur un socket non standard : exporter
> `DOCKER_HOST="$(docker context inspect -f '{{.Endpoints.docker.Host}}')"` avant le TP2.

## Utilisation rapide

```bash
# TP1
cd 01-hello-world && terraform init && terraform apply -auto-approve && cat hello.txt && terraform destroy -auto-approve

# TP2 (port 8080 par défaut, surchargeable)
cd 02-docker-nginx && terraform init
terraform plan -var external_port=8081 -out=tfplan && terraform apply tfplan
curl http://localhost:8081 && terraform destroy -var external_port=8081 -auto-approve

# TP3
kind create cluster --config 03-kind-k8s/kind-config.yaml
cd 03-kind-k8s && terraform init && terraform apply -auto-approve
kubectl --context kind-tf-lab -n tf-lab get deploy,po,svc
terraform destroy -auto-approve && kind delete cluster --name tf-lab

# TP4
cd 04-modules && terraform init && terraform apply && ls site/ && terraform destroy

# TP5
mkdir -p shared-state && cd 05-state-backend && terraform init && terraform apply -auto-approve
jq '.resources[0].instances[0].attributes.id' ../shared-state/terraform.tfstate
terraform destroy -auto-approve
```

## Bonnes pratiques appliquées

- Versions de Terraform et des providers **contraintes** (`required_version`, `~>`), fichiers `.terraform.lock.hcl` **versionnés** et générés pour linux/macOS/windows.
- `.gitignore` : aucun `*.tfstate`, `.terraform/`, `*.tfvars` ni fichier généré n'est poussé.
- Variables **typées, documentées et validées** (`validation {}`), outputs documentés.
- Images **taguées** (`nginx:1.27-alpine`, jamais `:latest`), port lié à `127.0.0.1`, healthcheck + `wait = true`.
- Kubernetes : `config_context` figé (pas de déploiement sur le mauvais cluster), namespace dédié, ressources `_v1`, requests/limits, probes readiness/liveness, labels `app.kubernetes.io/*`.
- Module sans dépendance implicite au répertoire courant (`output_dir` passé explicitement), documenté (README) et réutilisé via `for_each`.
- Workflow `plan -out=tfplan` → `apply tfplan` (on applique exactement ce qui a été relu).
- CI GitHub Actions : `terraform fmt -check` + `terraform validate` sur chaque TP.
