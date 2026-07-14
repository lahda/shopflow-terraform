# ----------------------------------------------------------------------------
# Instance CONTROL — control node Ansible (bastion d'automatisation)
# Créée uniquement si var.deploy_control_node = true
# ----------------------------------------------------------------------------
resource "aws_instance" "control" {
  count = var.deploy_control_node ? 1 : 0
  # 'count' avec une expression conditionnelle : si la variable est false,
  # count = 0 et Terraform ne crée AUCUNE instance de cette ressource.
  # Si tu retires cette condition et mets count = 1 en dur, l'instance
  # control serait toujours créée, même quand tu veux piloter ShopFlow
  # depuis ta machine locale plutôt que depuis une EC2 dédiée.

  ami                         = local.ami_id
  instance_type               = var.instance_type_control
  key_name                    = data.aws_key_pair.shopflow.key_name
  vpc_security_group_ids      = [aws_security_group.ssh.id]
  subnet_id                   = local.subnet_id
  associate_public_ip_address = true

  user_data                   = file("${path.module}/user_data/control-init.sh")
  user_data_replace_on_change = true
  # user_data_replace_on_change : si tu modifies control-init.sh, Terraform
  # recrée l'instance au prochain apply pour ré-exécuter le script au boot
  # (user_data ne s'exécute qu'au PREMIER démarrage, jamais automatiquement
  # après). Si tu retires cet argument, un changement du script ne serait
  # simplement pas pris en compte tant que l'instance existe déjà.

  root_block_device {
    volume_size = var.root_volume_size_gb
    volume_type = "gp3"
    encrypted   = true
    # encrypted = true : chiffre le volume au repos. Si tu le retires,
    # le volume par défaut n'est pas nécessairement chiffré selon la
    # configuration du compte AWS — bonne pratique de sécurité à garder.
  }

  tags = {
    Name        = "${var.project_name}-control-${var.environment}"
    Environment = var.environment
    Role        = "control"
  }
}

# ----------------------------------------------------------------------------
# Instance WEB — tier frontend (Nginx, déployé ensuite par le rôle Ansible webserver)
# ----------------------------------------------------------------------------
resource "aws_instance" "web" {
  ami                         = local.ami_id
  instance_type               = var.instance_type_web
  key_name                    = data.aws_key_pair.shopflow.key_name
  vpc_security_group_ids      = [aws_security_group.ssh.id, aws_security_group.web.id]
  subnet_id                   = local.subnet_id
  associate_public_ip_address = true

  user_data                   = file("${path.module}/user_data/base-init.sh")
  user_data_replace_on_change = true

  root_block_device {
    volume_size = var.root_volume_size_gb
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name        = "${var.project_name}-web-${var.environment}"
    Environment = var.environment
    Role        = "web"
  }
}

# ----------------------------------------------------------------------------
# Instance APP — tier backend (Docker, déployé ensuite par le rôle Ansible backend)
# ----------------------------------------------------------------------------
resource "aws_instance" "app" {
  ami                         = local.ami_id
  instance_type               = var.instance_type_app
  key_name                    = data.aws_key_pair.shopflow.key_name
  vpc_security_group_ids      = [aws_security_group.ssh.id, aws_security_group.app.id]
  subnet_id                   = local.subnet_id
  associate_public_ip_address = true

  user_data                   = file("${path.module}/user_data/app-init.sh")
  user_data_replace_on_change = true

  root_block_device {
    volume_size = var.root_volume_size_gb
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name        = "${var.project_name}-app-${var.environment}"
    Environment = var.environment
    Role        = "app"
  }
}

# ----------------------------------------------------------------------------
# Instance DB — tier base de données (PostgreSQL, déployé ensuite par le rôle Ansible database)
# ----------------------------------------------------------------------------
resource "aws_instance" "db" {
  ami                         = local.ami_id
  instance_type               = var.instance_type_db
  key_name                    = data.aws_key_pair.shopflow.key_name
  vpc_security_group_ids      = [aws_security_group.ssh.id, aws_security_group.db.id]
  subnet_id                   = local.subnet_id
  associate_public_ip_address = true

  user_data                   = file("${path.module}/user_data/base-init.sh")
  user_data_replace_on_change = true

  root_block_device {
    volume_size = var.root_volume_size_gb
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name        = "${var.project_name}-db-${var.environment}"
    Environment = var.environment
    Role        = "db"
  }
}
