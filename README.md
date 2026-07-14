# ShopFlow — Provisioning Terraform (4 instances EC2 Ubuntu)

Provisionne l'infrastructure ShopFlow sur AWS : **3 instances applicatives**
(`web`, `app`, `db`) + **1 instance control node** optionnelle (Ansible déjà
installé dessus au boot). Correspond au palier **v0.7** du cours ShopFlow.

## Ce qui est provisionné

| Instance | Rôle | Dépendances installées automatiquement (`user_data`) |
|---|---|---|
| `control` (optionnelle) | Control node Ansible | Python, venv, Ansible, ansible-lint, collections (`community.general`, `amazon.aws`, `community.docker`), boto3/botocore, git |
| `web` | Frontend Nginx | git (Nginx sera installé ensuite par le rôle Ansible `webserver`) |
| `app` | Backend | **Docker CE + Docker Compose plugin**, git |
| `db` | PostgreSQL | git (PostgreSQL sera installé ensuite par le rôle Ansible `database`) |

**Pourquoi Docker seulement sur `app` ?** C'est la seule instance du fil rouge
ShopFlow qui héberge un service conteneurisé (palier v0.6 du cours). Installer
Docker sur `web`/`db` serait inutile — ces tiers sont configurés directement
par des rôles Ansible classiques (paquets système), pas par des conteneurs.

## Réseau : VPC par défaut, référencé explicitement

Ce projet utilise le **VPC par défaut** de ta région AWS — mais de façon
**explicite** (fichier `vpc.tf`), pas implicite : `data "aws_vpc" "default"`
et `data "aws_subnets" "default"` vont chercher ce VPC et ses subnets, et
`terraform plan` échoue clairement si ton compte n'en a pas (au lieu de
laisser AWS deviner silencieusement au moment de la création des ressources).
Toutes les instances sont placées dans le même subnet (`local.subnet_id`,
premier subnet par défaut trouvé, trié pour rester stable entre deux plans),
avec IP publique explicitement activée (`associate_public_ip_address = true`).

**Si ton compte n'a pas de VPC par défaut** (supprimé manuellement, ou
politique d'organisation qui l'interdit) : `terraform plan` échouera avec une
erreur explicite du type *"no matching VPC found"*. Dans ce cas, il faut
créer un VPC dédié (`aws_vpc`, `aws_subnet`, `aws_internet_gateway`,
`aws_route_table`) — hors du périmètre de ce projet d'apprentissage, mais
une évolution naturelle pour un usage production réel (isolation réseau
complète, plusieurs AZ pour la haute disponibilité).

## Segmentation réseau (sécurité)

```
Internet ──▶ [web: 80, 443]
                 │
                 ▼ (uniquement depuis web)
             [app: 3000]
                 │
                 ▼ (uniquement depuis app)
             [db: 5432]
```

Seul `web` est exposé publiquement sur ses ports applicatifs. `app` n'est
joignable sur son port que depuis le security group `web`. `db` n'est
joignable que depuis le security group `app`. Le SSH (port 22) est ouvert
uniquement depuis `var.allowed_ssh_cidr` (ton IP), sur les 4 instances.

## Prérequis avant de lancer

1. **Terraform** ≥ 1.6 installé sur ta machine locale.
2. **Credentials AWS** configurés :
   ```bash
   aws configure
   # ou variables d'environnement AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY
   ```

3. **Paire de clés SSH créée manuellement** dans la console AWS (EC2 > Key
   Pairs > Create key pair), AVANT de lancer `terraform apply`. Télécharge le
   fichier `.pem` généré à ce moment-là (AWS ne le propose qu'une seule fois),
   place-le où tu veux localement (ex. `~/.ssh/shopflow-key.pem`) et applique
   `chmod 400` dessus toi-même. Renseigne ensuite le nom de la paire de clés
   dans `key_pair_name` et le chemin du fichier dans `ssh_private_key_path`
   (voir `terraform.tfvars.example`) — Terraform se contente de référencer
   cette paire de clés existante (voir `key_pair.tf`) et échoue explicitement
   si le nom ne correspond à rien dans la région ciblée.

## Utilisation

```bash
cp terraform.tfvars.example terraform.tfvars
# Édite terraform.tfvars : renseigne au minimum allowed_ssh_cidr (ton IP publique)

terraform init
terraform plan    # affiche ce qui va être créé, sans rien modifier
terraform apply   # crée réellement les 4 instances (demande confirmation "yes")
```

✅ **TEST après apply** :
```bash
terraform output ssh_config_snippet
```
Copie le résultat affiché dans `~/.ssh/config` (le chemin de la clé y est celui
renseigné dans `var.ssh_private_key_path`), puis :
```bash
ssh web "hostname"
ssh app "docker --version"
ssh db "git --version"
```
Si `control` a été provisionné :
```bash
ssh control "source ~/.venvs/ansible/bin/activate && ansible --version"
```

🐞 **DEBUG si `user_data` semble ne pas s'être exécuté** (ex. `docker --version`
échoue sur `app`) : le script tourne au **premier** démarrage, ce qui peut prendre
1 à 3 minutes après que l'instance apparaisse "running". Vérifie les logs directement :
```bash
ssh app "sudo cat /var/log/shopflow-init.log"
ssh app "sudo cat /var/log/cloud-init-output.log"
```

⚠️ **Sécurité — clé privée créée manuellement** : le fichier `.pem` téléchargé
depuis la console AWS lors de la création de la paire de clés n'existe qu'à
cet instant précis (AWS ne le propose plus jamais après coup) — range-le
immédiatement dans un endroit sûr (ex. `~/.ssh/`) avec `chmod 400`. Il est
exclu de Git via `.gitignore` (`*.pem`), mais ne doit ni être copié, ni
partagé par messagerie, ni laissé sur un poste partagé. Si tu le perds, il
faut créer une nouvelle paire de clés dans la console et mettre à jour
`key_pair_name`/`ssh_private_key_path` en conséquence.

## Générer l'inventaire Ansible directement depuis Terraform

```bash
terraform output -raw ansible_inventory_yaml > ../shopflow-ansible/inventory_terraform.yml
```
Ce fichier contient les groupes `web`/`app`/`db`/`control` — à compléter avec
les IPs réelles (`terraform output web_public_ip`, etc.) ou, mieux, à
remplacer par l'inventaire **dynamique** `amazon.aws.aws_ec2` dès que tu es
au palier v0.7 complet du cours (voir Partie 9 du document consolidé).

## Détruire l'infrastructure (fin de lab, pour ne pas payer inutilement)

```bash
terraform destroy
```
Demande confirmation avant de tout supprimer — aucune suppression silencieuse.
