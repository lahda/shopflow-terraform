terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
  # Les credentials AWS ne sont jamais codés ici : Terraform les récupère automatiquement
  # depuis les variables d'environnement (AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY),
  # ou depuis ~/.aws/credentials (profil par défaut ou celui défini par AWS_PROFILE).
}
