# Résout automatiquement l'AMI Ubuntu 22.04 LTS la plus récente pour la région
# ciblée, publiée par Canonical (propriétaire officiel, owner ID 099720109477).
# Évite de coder un ID d'AMI en dur, qui deviendrait obsolète ou invalide si tu
# changes de région AWS.

data "aws_ami" "ubuntu_2204" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

locals {
  # Si var.ami_ubuntu_2204 est renseignée explicitement (non vide), on l'utilise
  # telle quelle ; sinon on retombe sur l'AMI résolue automatiquement ci-dessus.
  # Si tu retires cette logique de fallback et que tu forces uniquement
  # var.ami_ubuntu_2204, il faudra alors obligatoirement fournir un ID d'AMI
  # valide à chaque déploiement, sous peine d'erreur Terraform explicite.
  ami_id = var.ami_ubuntu_2204 != "" ? var.ami_ubuntu_2204 : data.aws_ami.ubuntu_2204.id
}
