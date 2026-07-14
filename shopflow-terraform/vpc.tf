# ----------------------------------------------------------------------------
# Référence EXPLICITE au VPC par défaut de la région (plutôt que de compter sur
# le comportement implicite d'AWS quand vpc_id/subnet_id sont omis).
# ----------------------------------------------------------------------------

data "aws_vpc" "default" {
  default = true
  # 'default = true' : demande à Terraform de trouver le VPC par défaut de la
  # région (celui créé automatiquement par AWS à l'ouverture du compte, avec
  # un CIDR type 172.31.0.0/16). Si ce VPC par défaut a été supprimé (cas
  # fréquent sur les comptes AWS anciens ou nettoyés manuellement), ce data
  # source ÉCHOUE explicitement avec une erreur claire au moment du
  # 'terraform plan' — au lieu de laisser AWS deviner implicitement un VPC
  # au moment de la création des ressources, avec un risque d'erreur plus
  # tardive et moins compréhensible.
}

data "aws_subnets" "default" {
  count = var.subnet_id == "" ? 1 : 0
  # count évite d'appeler ec2:DescribeSubnets quand var.subnet_id est fourni —
  # nécessaire sur les comptes AWS dont une SCP interdit cet appel.

  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "default-for-az"
    values = ["true"]
    # Ne garde que les subnets marqués "par défaut" pour leur AZ — exactement
    # ceux créés automatiquement avec le VPC par défaut, un par zone de
    # disponibilité de la région (généralement 3 en eu-west-3).
  }
}

locals {
  # Si var.subnet_id est renseigné explicitement (non vide), on l'utilise tel
  # quel ; sinon on retombe sur le subnet résolu automatiquement ci-dessus.
  # On choisit explicitement UN SEUL subnet (le premier de la liste triée)
  # pour toutes les instances ShopFlow, afin qu'elles soient dans la même
  # zone de disponibilité — simplifie la latence réseau entre tiers pour ce
  # projet d'apprentissage. Si tu veux répartir les tiers sur plusieurs AZ
  # pour la haute disponibilité (recommandé en production réelle), remplace
  # cette valeur unique par un mapping explicite subnet ↔ tier dans
  # instances.tf plutôt que de toutes les placer sur local.subnet_id.
  subnet_id = var.subnet_id != "" ? var.subnet_id : sort(data.aws_subnets.default[0].ids)[0]
  # sort(...) : trie la liste des IDs de subnets par ordre alphabétique avant
  # de prendre le premier élément [0]. Sans ce tri, l'ordre renvoyé par l'API
  # AWS n'est pas garanti stable d'un 'terraform plan' à l'autre, ce qui
  # pourrait faire changer le subnet choisi (et donc recréer les instances)
  # sans raison entre deux exécutions.
}
