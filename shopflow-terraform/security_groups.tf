# ----------------------------------------------------------------------------
# Groupe de sécurité : accès SSH commun à toutes les instances
# ----------------------------------------------------------------------------
resource "aws_security_group" "ssh" {
  name        = "${var.project_name}-ssh-${var.environment}"
  description = "Autorise SSH depuis IP autorisee uniquement"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
    # Si tu remplaces var.allowed_ssh_cidr par "0.0.0.0/0", le port 22 devient
    # accessible depuis Internet entier — à éviter absolument hors environnement
    # de test jetable et surveillé.
  }

  egress {
    description = "Tout le trafic sortant autorise"
    from_port   = 0
    to_port     = 0
    protocol    = "-1" # "-1" signifie "tous les protocoles" en Terraform/AWS
    cidr_blocks = ["0.0.0.0/0"]
    # Si tu retires ce bloc egress entièrement, AWS applique par défaut une règle
    # de sortie ouverte de toute façon pour un security group nouvellement créé —
    # mais le déclarer explicitement documente l'intention et évite toute ambiguïté
    # si la règle par défaut change un jour côté AWS.
  }

  tags = {
    Name        = "${var.project_name}-ssh-${var.environment}"
    Environment = var.environment
  }
}

# ----------------------------------------------------------------------------
# Groupe de sécurité : tier web (Nginx, HTTP/HTTPS publics)
# ----------------------------------------------------------------------------
resource "aws_security_group" "web" {
  name        = "${var.project_name}-web-${var.environment}"
  description = "Autorise HTTP/HTTPS depuis Internet, pour le frontend ShopFlow"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    # Volontairement ouvert à tous : c'est un frontend web public, contrairement
    # au SSH. Si tu restreins ce cidr_blocks, seuls les IP listées pourront
    # accéder au site — utile en pré-lancement, pas pour un site public final.
  }

  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-web-${var.environment}"
    Environment = var.environment
  }
}

# ----------------------------------------------------------------------------
# Groupe de sécurité : tier app (backend), accessible UNIQUEMENT depuis le web
# ----------------------------------------------------------------------------
resource "aws_security_group" "app" {
  name        = "${var.project_name}-app-${var.environment}"
  description = "Autorise le port applicatif uniquement depuis le tier web (jamais depuis Internet)"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description     = "API backend, accessible uniquement depuis le tier web"
    from_port       = 3000
    to_port         = 3000
    protocol        = "tcp"
    security_groups = [aws_security_group.web.id]
    # security_groups (au lieu de cidr_blocks) référence un AUTRE security group
    # plutôt qu'une plage d'IP fixe — la règle reste valide même si les IP des
    # instances web changent (redémarrage, remplacement...). Si tu remplaces
    # ceci par cidr_blocks = ["0.0.0.0/0"], le backend deviendrait accessible
    # directement depuis Internet, contournant le frontend — faille de sécurité.
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-app-${var.environment}"
    Environment = var.environment
  }
}

# ----------------------------------------------------------------------------
# Groupe de sécurité : tier db, accessible UNIQUEMENT depuis le tier app
# ----------------------------------------------------------------------------
resource "aws_security_group" "db" {
  name        = "${var.project_name}-db-${var.environment}"
  description = "Autorise PostgreSQL uniquement depuis le tier app (jamais depuis Internet, jamais depuis le web)"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description     = "PostgreSQL, accessible uniquement depuis le tier app"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-db-${var.environment}"
    Environment = var.environment
  }
}
