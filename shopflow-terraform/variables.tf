# ----------------------------------------------------------------------------
# Variables générales
# ----------------------------------------------------------------------------

variable "aws_region" {
  description = "Région AWS où provisionner les instances"
  type        = string
  default     = "eu-west-1"
}

variable "environment" {
  description = "Nom de l'environnement (utilisé dans les tags : staging, production...)"
  type        = string
  default     = "staging"
}

variable "project_name" {
  description = "Préfixe utilisé pour nommer toutes les ressources (tags Name, groupes de sécurité...)"
  type        = string
  default     = "shopflow"
}

# ----------------------------------------------------------------------------
# Accès SSH
# ----------------------------------------------------------------------------

variable "key_pair_name" {
  description = <<-EOT
    Nom de la paire de clés EC2 EXISTANTE, créée manuellement dans la console
    AWS (EC2 > Key Pairs > Create key pair) AVANT de lancer 'terraform apply'.
    Terraform ne fait que la référencer (voir key_pair.tf) — si le nom ne
    correspond à aucune paire de clés existante dans la région ciblée,
    'terraform plan' échoue avec une erreur explicite.
  EOT
  type        = string
  default     = "shopflow-key"
}

variable "ssh_private_key_path" {
  description = <<-EOT
    Chemin local vers le fichier .pem téléchargé au moment de la création
    manuelle de la paire de clés dans la console AWS (ex: "~/.ssh/shopflow-key.pem").
    Utilisé uniquement pour générer les outputs "ssh_config_snippet" — pense à
    'chmod 400' ce fichier toi-même, Terraform ne le gère plus.
  EOT
  type        = string
  default     = "~/.ssh/shopflow-key.pem"
}

variable "allowed_ssh_cidr" {
  description = "Bloc CIDR autorisé à se connecter en SSH (ex: \"203.0.113.5/32\" pour ton IP uniquement). Ne JAMAIS laisser 0.0.0.0/0 en production."
  type        = string
  # Aucune valeur par défaut volontairement : on force la personne qui déploie
  # à réfléchir à cette valeur plutôt que d'hériter d'un défaut trop permissif.
}

# ----------------------------------------------------------------------------
# Instances
# ----------------------------------------------------------------------------

variable "ami_ubuntu_2204" {
  description = <<-EOT
    ID de l'AMI Ubuntu 22.04 LTS pour la région choisie. Les AMI Ubuntu officielles
    de Canonical ont un ID différent par région AWS — vérifie le tien sur
    https://cloud-images.ubuntu.com/locator/ec2/ si tu changes de région,
    ou laisse le data source 'data.aws_ami.ubuntu_2204' (voir main.tf) résoudre
    automatiquement la dernière AMI disponible sans avoir à la coder en dur ici.
  EOT
  type        = string
  default     = "" # Laisser vide : le data source ami.tf résout automatiquement l'AMI
}

variable "subnet_id" {
  description = <<-EOT
    ID du subnet à utiliser pour toutes les instances (ex: "subnet-0123456789abcdef0").
    Si renseigné, court-circuite le data source 'data.aws_subnets.default' (voir vpc.tf),
    utile sur les comptes AWS dont une SCP interdit ec2:DescribeSubnets.
  EOT
  type        = string
  default     = "" # Laisser vide : le data source vpc.tf résout automatiquement le subnet
}

variable "instance_type_control" {
  description = "Type d'instance pour le control node (Ansible)"
  type        = string
  default     = "t3.micro"
}

variable "instance_type_web" {
  description = "Type d'instance pour le tier frontend (Nginx)"
  type        = string
  default     = "t3.micro"
}

variable "instance_type_app" {
  description = "Type d'instance pour le tier backend (Docker)"
  type        = string
  default     = "t3.medium" # Docker + backend nécessitent un peu plus de RAM que t3.micro
}

variable "instance_type_db" {
  description = "Type d'instance pour le tier base de données (PostgreSQL)"
  type        = string
  default     = "t3.medium"
}

variable "root_volume_size_gb" {
  description = "Taille du volume racine (Go) pour chaque instance"
  type        = number
  default     = 20
}

variable "deploy_control_node" {
  description = <<-EOT
    Si true (par défaut), provisionne une 4e instance EC2 dédiée comme control node
    Ansible (bastion d'automatisation). Si false, seules 3 instances sont créées
    (web, app, db) — dans ce cas, c'est ta machine locale qui joue le rôle de
    control node, comme dans le reste du cours ShopFlow.
  EOT
  type        = bool
  default     = true
}
