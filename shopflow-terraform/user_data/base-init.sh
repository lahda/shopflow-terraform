#!/usr/bin/env bash
# user_data/base-init.sh
# Exécuté sur les instances "web" et "db". Volontairement minimal : ces tiers
# n'ont PAS besoin de Docker (Nginx et PostgreSQL sont installés directement
# par les rôles Ansible correspondants — voir Parties 4 et 5 du cours ShopFlow).
# On installe seulement git, au cas où un déploiement futur nécessiterait de
# cloner un dépôt directement sur la machine (ex. artefacts applicatifs).

set -euxo pipefail
exec > >(tee /var/log/shopflow-init.log) 2>&1

echo "=== Démarrage de l'initialisation de base ShopFlow ==="

apt-get update -y
apt-get upgrade -y
apt-get install -y git

echo "=== Initialisation de base terminée ==="
git --version
# Rappel : Python 3 est déjà présent nativement sur l'AMI Ubuntu 22.04 officielle,
# donc pas besoin de l'installer ici — c'est le seul prérequis strict pour
# qu'Ansible puisse ensuite gérer cette machine à distance.
